"""Declares placeholder order explicitly in every ARB file.

Flutter's gen-l10n orders the parameters of a message alphabetically unless the
message has `@key` metadata. A message such as "{rating} ({count})" would then
generate `ratingSummary(count, rating)`, which silently swaps arguments because
both are `Object`. This tool writes metadata listing the placeholders in the
order they appear, so generated parameters always match the reading order.

Run from the workspace root after adding or changing messages:

    python tool/arb_placeholders.py
"""
import glob
import io
import json
from collections import OrderedDict


def placeholders(message):
    """Returns [(name, is_plural)] in order of first appearance."""
    found = OrderedDict()

    def parse(text):
        i = 0
        while i < len(text):
            if text[i] != '{':
                i += 1
                continue
            depth, j = 1, i + 1
            while j < len(text) and depth:
                depth += {'{': 1, '}': -1}.get(text[j], 0)
                j += 1
            inner = text[i + 1:j - 1]
            head = inner.split(',', 2)
            name = head[0].strip()
            if name.isidentifier():
                kind = head[1].strip() if len(head) > 1 else ''
                found[name] = found.get(name, False) or kind == 'plural'
                if len(head) > 2:
                    # Options look like `key{message}`; recurse into each message.
                    options, k = head[2], 0
                    while k < len(options):
                        if options[k] == '{':
                            d, m = 1, k + 1
                            while m < len(options) and d:
                                d += {'{': 1, '}': -1}.get(options[m], 0)
                                m += 1
                            parse(options[k + 1:m - 1])
                            k = m
                        else:
                            k += 1
            i = j

    parse(message)
    return list(found.items())


changed = 0
for path in sorted(glob.glob('**/l10n/*_en.arb', recursive=True)):
    source = json.load(io.open(path, encoding='utf-8'), object_pairs_hook=OrderedDict)
    result = OrderedDict()
    for key, value in source.items():
        if key.startswith('@') and not key.startswith('@@'):
            continue
        result[key] = value
        if key.startswith('@@'):
            continue
        names = placeholders(value)
        if names:
            result['@' + key] = {
                'placeholders': OrderedDict((n, {'type': 'int'} if plural else {}) for n, plural in names)
            }
    text = json.dumps(result, ensure_ascii=False, indent=2) + '\n'
    if text != io.open(path, encoding='utf-8').read():
        io.open(path, 'w', encoding='utf-8', newline='\n').write(text)
        changed += 1
print('ARB files updated:', changed)
