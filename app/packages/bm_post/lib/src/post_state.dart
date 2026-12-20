import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The outcome of preparing one photo on the phone.
sealed class PhotoResult {
  const PhotoResult();
}

final class PhotoReady extends PhotoResult {
  const PhotoReady(this.bytes);

  /// WebP of at most 100 KB with rotation applied and EXIF removed.
  final Uint8List bytes;
}

final class PhotoTooSmall extends PhotoResult {
  const PhotoTooSmall();
}

/// Could not be reduced to 100 KB even at the 1080 px, quality 60 floor.
final class PhotoCannotReduce extends PhotoResult {
  const PhotoCannotReduce();
}

final class PhotoUnreadable extends PhotoResult {
  const PhotoUnreadable();
}

/// Picks photos and compresses them on the phone (section 5.6, MEDIA-02).
/// Originals are never uploaded.
abstract interface class PhotoPipeline {
  Future<List<XFile>> pickFromGallery();
  Future<XFile?> takePhoto();
  Future<PhotoResult> prepare(XFile file);
}

class DevicePhotoPipeline implements PhotoPipeline {
  DevicePhotoPipeline({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<List<XFile>> pickFromGallery() => _picker.pickMultiImage();

  /// Camera permission is requested by the platform only at this moment.
  @override
  Future<XFile?> takePhoto() => _picker.pickImage(source: ImageSource.camera);

  @override
  Future<PhotoResult> prepare(XFile file) async {
    try {
      final source = await file.readAsBytes();
      if (source.isEmpty || source.length > PhotoRules.maxSourceBytes) return const PhotoUnreadable();
      final codec = await ui.instantiateImageCodec(source);
      final frame = await codec.getNextFrame();
      final width = frame.image.width;
      final height = frame.image.height;
      frame.image.dispose();
      codec.dispose();
      final longSide = width > height ? width : height;
      if (longSide < PhotoRules.minLongSidePx) return const PhotoTooSmall();
      final landscape = width >= height;
      final bytes = await PhotoRules.compress((step) async {
        // Never upscale: a photo smaller than the step keeps its own size.
        final target = step.longSidePx < longSide ? step.longSidePx : longSide;
        return FlutterImageCompress.compressWithList(
          source,
          minWidth: landscape ? target : 1,
          minHeight: landscape ? 1 : target,
          quality: step.quality,
          format: CompressFormat.webp,
          autoCorrectionAngle: true,
          // Removes all location and camera data.
          keepExif: false,
        );
      });
      return bytes == null ? const PhotoCannotReduce() : PhotoReady(Uint8List.fromList(bytes));
    } on Exception {
      return const PhotoUnreadable();
    }
  }
}

final photoPipelineProvider = Provider<PhotoPipeline>((ref) => DevicePhotoPipeline());

/// A document photo ready to send to the moderators (PRIV-03).
@immutable
class PickedDocument {
  const PickedDocument(this.bytes, this.contentType);

  final Uint8List bytes;
  final String contentType;
}

/// Takes or picks a photo of a requested document. Documents are read by a
/// moderator, so they are kept sharp (larger than listing photos) but still
/// reduced on the phone to save data.
abstract interface class DocumentSource {
  /// Null when the user cancels.
  Future<PickedDocument?> pick({required bool camera});
}

/// Documents a moderator may receive: at most 5 MB each (server rule).
abstract final class DocumentRules {
  static const int maxBytes = 5 * 1024 * 1024;

  /// The type of an image by its first bytes, or null when it is not a
  /// JPEG, PNG or WebP image.
  static String? typeOf(List<int> b) {
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
    if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
    if (b.length >= 12 &&
        String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    return null;
  }
}

/// Thrown when a picked file is not a readable image.
class DocumentUnreadable implements Exception {
  const DocumentUnreadable();
}

class DeviceDocumentSource implements DocumentSource {
  DeviceDocumentSource({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedDocument?> pick({required bool camera}) async {
    // 2400 px keeps small print readable; quality 85 keeps most under 1 MB.
    final file = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 85,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final type = DocumentRules.typeOf(bytes);
    if (type == null) throw const DocumentUnreadable();
    return PickedDocument(bytes, type);
  }
}

final documentSourceProvider = Provider<DocumentSource>((ref) => DeviceDocumentSource());

final declarationProvider = FutureProvider.autoDispose<DeclarationText>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).publisher.declaration();
});

final myListingsProvider = FutureProvider.autoDispose<List<PublisherListing>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  final api = ref.watch(apiProvider).publisher;
  var alive = true;
  ref.onDispose(() => alive = false);
  return cachedFirst(
    read: (from) => api.myListings(from: from),
    onSaved: (saved) => alive ? ref.state = AsyncData(saved) : null,
  );
});

enum SaveStatus { idle, saving, saved, offline }

@immutable
class PostState {
  const PostState({
    this.content = const ListingContent(),
    this.listingId,
    this.status = ListingStatus.draft,
    this.original,
    this.save = SaveStatus.idle,
    this.loading = false,
    this.loadError,
    this.uploading = 0,
    this.localPhotos = const {},
  });

  final ListingContent content;
  final String? listingId;
  final ListingStatus status;

  /// The content as last loaded from the server, to detect review-triggering
  /// edits to a live listing (section 5.8).
  final ListingContent? original;
  final SaveStatus save;
  final bool loading;
  final Object? loadError;
  final int uploading;

  /// Bytes of photos uploaded in this session, for instant display before
  /// the server has made its thumbnail.
  final Map<String, Uint8List> localPhotos;

  bool get isLiveEdit => status.isLive;
  bool get needsReview => isLiveEdit && original != null && EditImpact.needsReview(original!, content);

  PostState copyWith({
    ListingContent? content,
    String? listingId,
    ListingStatus? status,
    ListingContent? original,
    SaveStatus? save,
    bool? loading,
    Opt<Object>? loadError,
    int? uploading,
    Map<String, Uint8List>? localPhotos,
  }) => PostState(
    content: content ?? this.content,
    listingId: listingId ?? this.listingId,
    status: status ?? this.status,
    original: original ?? this.original,
    save: save ?? this.save,
    loading: loading ?? this.loading,
    loadError: loadError == null ? this.loadError : loadError.value,
    uploading: uploading ?? this.uploading,
    localPhotos: localPhotos ?? this.localPhotos,
  );
}

/// The listing form's state. Drafts autosave to the server, and to the phone
/// first so nothing is lost offline; submitting needs internet (SRS 28.2).
/// A live listing is saved only when the publisher chooses Save changes.
class PostController extends AutoDisposeFamilyNotifier<PostState, String?> {
  static const Duration _autosaveDelay = Duration(milliseconds: 1200);
  static const String _localKeyPrefix = 'post.draft.';
  static const String _newDraft = 'new';

  Timer? _timer;
  Future<void>? _saving;
  bool _dirty = false;
  bool _disposed = false;
  String? _owner;

  @override
  PostState build(String? arg) {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
    });
    // A draft belongs to one account; it is never shown to another.
    _owner = ref.watch(currentUserProvider.select((u) => u?.id));
    if (arg != null) {
      Future.microtask(_load);
      return PostState(listingId: arg, loading: true);
    }
    final local = _readLocal(null);
    // An unsynced local draft is sent as soon as the form is used.
    _dirty = local != null;
    // Tenants post Room / Roommate only (LIST-02).
    final role = ref.read(currentUserProvider)?.role;
    return PostState(
      content: local ?? ListingContent(category: role == UserRole.tenant ? PropertyCategory.roommate : null),
    );
  }

  PublisherApi get _api => ref.read(apiProvider).publisher;
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  String _key(String? listingId) => '$_localKeyPrefix$_owner.${listingId ?? _newDraft}';

  /// State changes after the form has closed are dropped, so a save that
  /// finishes late can never throw.
  void _set(PostState Function(PostState s) change) {
    if (!_disposed) state = change(state);
  }

  ListingContent? _readLocal(String? listingId) {
    if (_owner == null) return null;
    final raw = _prefs.getString(_key(listingId));
    if (raw == null) return null;
    try {
      return contentFromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } on Exception {
      return null;
    }
  }

  Future<void> _load() async {
    final id = arg!;
    try {
      final listing = await _api.myListing(id);
      // Edits made offline to a draft are kept and synced; a live listing
      // always opens as the server has it.
      final local = listing.status == ListingStatus.draft ? _readLocal(id) : null;
      _dirty = local != null;
      _set(
        (_) => PostState(
          listingId: listing.id,
          content: local ?? listing.content,
          original: listing.content,
          status: listing.status,
        ),
      );
    } on ApiException catch (e) {
      // Offline with a local copy: the draft still opens.
      final local = e.code == ApiErrorCode.network ? _readLocal(id) : null;
      if (local != null) {
        _dirty = true;
        _set((_) => PostState(listingId: id, content: local, save: SaveStatus.offline));
      } else {
        _set((s) => s.copyWith(loading: false, loadError: Opt(e)));
      }
    }
  }

  Future<void> reload() async {
    _set((_) => PostState(listingId: arg, loading: true));
    await _load();
  }

  /// Applies an edit. Drafts schedule an autosave; live listings wait for
  /// an explicit save so tenants never see half-finished edits.
  void edit(ListingContent Function(ListingContent c) change) {
    if (_disposed) return;
    state = state.copyWith(content: change(state.content));
    _dirty = true;
    if (state.isLiveEdit) return;
    _writeLocal();
    _timer?.cancel();
    // A refused autosave keeps the draft on the phone; the reason is shown
    // when the publisher next saves or submits.
    _timer = Timer(_autosaveDelay, () => unawaited(flush().catchError((Object _) => false)));
  }

  void _writeLocal() => unawaited(_prefs.setString(_key(state.listingId), jsonEncode(contentToJson(state.content))));

  /// Saves pending changes now. Returns false when the server could not be
  /// reached; the draft stays safe on the phone.
  Future<bool> flush() async {
    _timer?.cancel();
    if (_saving != null) await _saving;
    if (_disposed && !_dirty) return true;
    if (!_dirty && state.listingId != null) return true;
    final completer = Completer<void>();
    _saving = completer.future;
    _dirty = false;
    // Read everything needed up front: the form may close while saving.
    final prefs = _prefs;
    final api = _api;
    final idBefore = state.listingId;
    final keyBefore = _key(idBefore);
    final content = state.content;
    final container = ref.container;
    _set((s) => s.copyWith(save: SaveStatus.saving));
    try {
      final saved = await api.saveListing(idBefore, content);
      // The copy that was just saved is no longer needed on the phone. A new
      // draft now has an ID, so its unsaved copy must go or it would come
      // back as a second draft next time.
      unawaited(prefs.remove(keyBefore));
      container.invalidate(myListingsProvider);
      if (_disposed) return true;
      // Keep what the user typed meanwhile; adopt the server's id and status.
      state = state.copyWith(listingId: saved.id, status: saved.status, save: SaveStatus.saved);
      if (saved.status.isLive) state = state.copyWith(original: saved.content);
      if (_dirty && !state.isLiveEdit) _writeLocal();
      return true;
    } on ApiException catch (e) {
      _dirty = true;
      _set((s) => s.copyWith(save: e.code == ApiErrorCode.network ? SaveStatus.offline : SaveStatus.idle));
      if (e.code != ApiErrorCode.network) rethrow;
      return false;
    } finally {
      _saving = null;
      completer.complete();
    }
  }

  /// Compresses and uploads one photo. Other photos keep uploading when one
  /// fails (MEDIA-03).
  Future<PhotoResult> addPhoto(XFile file, PhotoLabel label) async {
    _set((s) => s.copyWith(uploading: s.uploading + 1));
    try {
      final result = await ref.read(photoPipelineProvider).prepare(file);
      if (result is! PhotoReady || _disposed) return result;
      // A photo belongs to a listing, so the draft must exist first.
      if (state.listingId == null) await flush();
      final id = _disposed ? null : state.listingId;
      if (id == null) throw const ApiException(ApiErrorCode.network);
      final photo = await _api.uploadPhoto(id, result.bytes, label);
      if (_disposed) return result;
      final first = state.content.photos.isEmpty;
      state = state.copyWith(localPhotos: {...state.localPhotos, photo.id: result.bytes});
      // The main room photo is the cover by default.
      edit(
        (c) => c.copyWith(
          photos: [
            ...c.photos,
            photo.copyWith(isCover: first),
          ],
        ),
      );
      return result;
    } finally {
      _set((s) => s.copyWith(uploading: s.uploading - 1));
    }
  }

  /// Signs and submits. Submitting needs internet: an unsaved draft is never
  /// submitted from a stale copy.
  Future<PublisherListing> submit(DeclarationSignature signature) async {
    final saved = await flush();
    final id = _disposed ? null : state.listingId;
    if (!saved || id == null) throw const ApiException(ApiErrorCode.network);
    final listing = await _api.submit(id, signature);
    _set((s) => s.copyWith(status: listing.status));
    if (!_disposed) ref.invalidate(myListingsProvider);
    return listing;
  }
}

final postProvider = NotifierProvider.autoDispose.family<PostController, PostState, String?>(PostController.new);
