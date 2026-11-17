// Erzeugt Sources/GitMenuCore/CodeLanguages.swift aus der Sprachtabelle von VS Code Counter
// (uctakeoff.vscode-counter, MIT) und den Sprachen, die VS Code selbst und die installierten
// Erweiterungen mitbringen – so wie VS Code Counter sie beim Zählen zusammenführt.
//
//   node scripts/make-code-languages.mjs > Sources/GitMenuCore/CodeLanguages.swift
import { createRequire } from 'node:module';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const home = os.homedir();
const extensionsDir = path.join(home, '.vscode/extensions');
const counterDir = fs.readdirSync(extensionsDir)
  .filter(n => n.startsWith('uctakeoff.vscode-counter-'))
  .sort((a, b) => a.localeCompare(b, undefined, { numeric: true }))
  .pop();
if (!counterDir) throw new Error('VS Code Counter ist nicht installiert.');
const counterPath = path.join(extensionsDir, counterDir);
const require = createRequire(path.join(counterPath, 'out/extension.js'));
const { internalDefinitions } = require('./internalDefinitions.js');
const JSONC = require('jsonc-parser');
const license = fs.readFileSync(path.join(counterPath, 'LICENSE.txt'), 'utf8').trim();

const strings = v => typeof v === 'string' ? [v] : Array.isArray(v) ? v.filter(x => typeof x === 'string') : [];
const pairs = v => (Array.isArray(v) && typeof v[0] === 'string' && typeof v[1] === 'string') ? [[v[0], v[1]]]
  : Array.isArray(v) ? v.flatMap(pairs) : [];

const langs = new Map();
const append = (id, value) => {
  if (!langs.has(id)) langs.set(id, { aliases: [], filenames: [], extensions: [], lineComments: [], blockComments: [], blockStrings: [], lineStrings: [], blockStringAsComment: false });
  const l = langs.get(id);
  l.aliases.push(...strings(value.aliases));
  l.filenames.push(...strings(value.filenames));
  l.extensions.push(...strings(value.extensions));
  l.lineComments.push(...strings(value.lineComments));
  l.blockComments.push(...pairs(value.blockComments));
  l.blockStrings.push(...pairs(value.blockStrings));
  l.lineStrings.push(...pairs(value.lineStrings));
  l.blockStringAsComment = l.blockStringAsComment || !!value.blockStringAsComment;
  return l;
};
for (const [id, value] of Object.entries(internalDefinitions)) append(id, value);

// Wie vscode.extensions.all: erst die eingebauten Erweiterungen, dann die installierten.
const builtinDir = '/Applications/Visual Studio Code.app/Contents/Resources/app/extensions';
const extensionFolders = [
  ...(fs.existsSync(builtinDir) ? fs.readdirSync(builtinDir).sort().map(n => path.join(builtinDir, n)) : []),
  ...fs.readdirSync(extensionsDir).sort().map(n => path.join(extensionsDir, n)),
];
for (const folder of extensionFolders) {
  let pkg;
  try { pkg = JSON.parse(fs.readFileSync(path.join(folder, 'package.json'), 'utf8')); } catch { continue; }
  const languages = pkg?.contributes?.languages;
  if (!Array.isArray(languages)) continue;
  for (const l of languages) {
    if (typeof l?.id !== 'string') continue;
    const lang = append(l.id, l);
    if (!l.configuration) continue;
    let conf;
    try { conf = JSONC.parse(fs.readFileSync(path.join(folder, l.configuration), 'utf8')); } catch { continue; }
    if (conf?.comments) {
      lang.lineComments.push(...strings(conf.comments.lineComment));
      lang.blockComments.push(...pairs(conf.comments.blockComment));
    }
    if (Array.isArray(conf?.autoClosingPairs)) {
      lang.lineStrings.push(...conf.autoClosingPairs
        .map(v => Array.isArray(v) ? v : [v?.open, v?.close])
        .filter(v => typeof v[0] === 'string' && typeof v[1] === 'string' && !'[{('.includes(v[0])));
    }
  }
}

// Doppeltes entfernen wie LineCounterTable (bei Paaren gewinnt der letzte Schluss zum selben Anfang).
const uniquePairs = list => [...new Map(list)];
const swift = s => JSON.stringify(s); // JSON-Strings sind gültige Swift-Literale (bis auf \u-Escapes, die hier nicht vorkommen)
const list = a => `[${a.map(swift).join(', ')}]`;
const pairList = a => `[${a.map(([o, c]) => `(${swift(o)}, ${swift(c)})`).join(', ')}]`;

const out = [];
out.push('// Erzeugt von scripts/make-code-languages.mjs – nicht von Hand ändern.');
out.push(`// Quelle: VS Code Counter (${counterDir}) und die Sprachdefinitionen von VS Code.`);
out.push('//');
for (const line of license.split('\n')) out.push(('// ' + line).trimEnd());
out.push('');
out.push('extension CodeLanguage {');
out.push('    /// In der Reihenfolge, in der VS Code Counter sie einliest: Bei gleicher Endung gewinnt die spätere.');
out.push('    static let all: [CodeLanguage] = [');
for (const [id, l] of langs) {
  const aliases = [...new Set(l.aliases)];
  const blockComments = uniquePairs(l.blockComments);
  const blockStrings = uniquePairs(l.blockStrings);
  const lineStrings = uniquePairs(l.lineStrings).filter(p =>
    blockStrings.every(b => !p[0].startsWith(b[0])) && blockComments.every(b => !p[0].startsWith(b[0])));
  const extensions = [...new Set(l.extensions.map(e => (e.startsWith('.') ? e : '.' + e).toLowerCase()))];
  const filenames = [...new Set(l.filenames.map(f => f.toLowerCase()))];
  if (extensions.length === 0 && filenames.length === 0) continue; // ließe sich nie zuordnen
  out.push('        CodeLanguage(');
  out.push(`            name: ${swift(aliases[0] ?? id)},`);
  out.push(`            extensions: ${list(extensions)},`);
  out.push(`            filenames: ${list(filenames)},`);
  out.push(`            lineComments: ${list([...new Set(l.lineComments)])},`);
  out.push(`            blockComments: ${pairList(blockComments)},`);
  out.push(`            blockStrings: ${pairList(blockStrings)},`);
  out.push(`            lineStrings: ${pairList(lineStrings)}${l.blockStringAsComment ? ',' : ''}`);
  if (l.blockStringAsComment) out.push('            blockStringAsComment: true');
  out.push('        ),');
}
out.push('    ]');
out.push('}');
console.log(out.join('\n'));
