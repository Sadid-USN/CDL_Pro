"""Compare Firestore chapters snapshots. Outputs only metadata and IDs."""
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

LANGUAGES = ('en', 'ru', 'uk', 'es')
EXPECTED = {
    'general_knowledge': (800, 50), 'combination': (190, 25),
    'airBrakes': (150, 25), 'tanker': (107, 20),
    'doubleAndTriple': (80, 20), 'hazMat': (60, 30),
}


def unique(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError('Duplicate JSON key')
    return result


def audit(root):
    reference = {}
    findings = defaultdict(list)
    for lang in LANGUAGES:
        data = (root / f'{lang}.json').read_bytes()
        document = json.loads(data.decode('utf-8'), object_pairs_hook=unique)
        chapters = document['chapters']
        if set(chapters) != set(EXPECTED):
            raise ValueError(f'Unexpected chapter set in {lang}')
        print(lang, len(data), sha256(data).hexdigest())
        for name, (total, free) in EXPECTED.items():
            chapter = chapters[name]
            path = f'{lang}/{name}'
            questions = chapter['questions']
            if (chapter['total'], chapter['free_limit']) != (total, free):
                findings['quota'].append(path)
            expected = {str(i) for i in range(1, total + 1)}
            for kind, ids in [('missing', expected - questions.keys()),
                              ('unexpected', questions.keys() - expected)]:
                findings[kind].extend(f'{path}/{i}' for i in sorted(ids, key=int))
            if name == 'hazMat' and list(questions) != [str(i) for i in range(1, 61)]:
                findings['hazMat_order'].append(path)
            seen = Counter()
            for key, item in questions.items():
                location = f'{path}/{key}'
                if item.get('id') != key:
                    findings['id'].append(location)
                text = item.get('question')
                options = item['options']
                correct = item['correct_option']
                values = [text, item.get('description'), *options.values()]
                if not all(isinstance(v, str) and v.strip() for v in values):
                    findings['empty_or_type'].append(location)
                if not isinstance(options, dict) or len(options) < 2 or correct not in options:
                    findings['invalid_answer'].append(location)
                if len(set(options.values())) != len(options):
                    findings['duplicate_option'].append(location)
                if lang in ('ru', 'uk') and not re.search('[А-яІіЇїЄєҐґ]', text):
                    findings['check_language'].append(location)
                seen[' '.join(text.casefold().split())] += 1
                if seen[' '.join(text.casefold().split())] > 1:
                    findings['repeated_prompt'].append(location)
                signature = (set(options), correct)
                if lang == 'en':
                    reference[name, key] = signature
                elif (name, key) in reference and reference[name, key] != signature:
                    findings['compare_to_en'].append(location)
    return {key: ids for key, ids in findings.items() if ids}


if __name__ == '__main__':
    root = Path(sys.argv[1])
    report = audit(root)
    print({key: len(items) for key, items in report.items()})
    print(json.dumps(report, indent=2))
    sys.exit(bool(report))
