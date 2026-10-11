"""Lee el catálogo de una base migrada y genera modelo.dbml y diagramas relacionales (Graphviz)."""
import json, subprocess, sys, os

PSQL = os.environ.get('PSQL', 'psql -h /tmp -p 5433 -U postgres -d nutrisaas_limpia').split()
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'

def q(sql):
    r = subprocess.run(PSQL + ['-At', '-c', sql], capture_output=True, text=True, check=True)
    return r.stdout.strip()

data = json.loads(q("""
SELECT json_agg(t ORDER BY t.orden) FROM (
  SELECT c.relname AS tabla, c.oid::int AS orden,
    obj_description(c.oid) AS comentario,
    (SELECT json_agg(json_build_object(
        'col', a.attname, 'tipo', format_type(a.atttypid, a.atttypmod),
        'nn', a.attnotnull, 'gen', a.attgenerated <> '' OR a.attidentity <> '',
        'ident', a.attidentity <> '') ORDER BY a.attnum)
     FROM pg_attribute a WHERE a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped) AS columnas,
    (SELECT json_agg(json_build_object('tipo', k.contype,
        'cols', (SELECT json_agg(a.attname ORDER BY x.n) FROM unnest(k.conkey) WITH ORDINALITY x(attnum, n) JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum = x.attnum),
        'ref', k.confrelid::regclass::text,
        'refcols', (SELECT json_agg(a.attname ORDER BY x.n) FROM unnest(k.confkey) WITH ORDINALITY x(attnum, n) JOIN pg_attribute a ON a.attrelid = k.confrelid AND a.attnum = x.attnum)))
     FROM pg_constraint k WHERE k.conrelid = c.oid AND k.contype IN ('p','f','u')) AS restricciones
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relkind IN ('r','p') AND NOT c.relispartition
) t;"""))

with open(os.path.join(OUT, 'tablas.json'), 'w') as f:
    json.dump(data, f, ensure_ascii=False, indent=1)

def corto(t):
    for a, b in [('character varying', 'varchar'), ('timestamp with time zone', 'timestamptz'),
                 ('time without time zone', 'time'), ('character', 'char')]:
        t = t.replace(a, b)
    return t

# ---------- DBML ----------
lines = ['// NutriSaaS — modelo de datos (generado desde la base migrada V1–V3)', '// Pegar en https://dbdiagram.io para visualizar', '']
refs = []
for t in data:
    cons = t['restricciones'] or []
    pk = next((k['cols'] for k in cons if k['tipo'] == 'p'), [])
    uniq1 = {k['cols'][0] for k in cons if k['tipo'] == 'u' and len(k['cols']) == 1}
    lines.append(f"Table {t['tabla']} {{")
    for c in t['columnas']:
        attrs = []
        if len(pk) == 1 and c['col'] in pk: attrs.append('pk')
        if c['ident']: attrs.append('increment')
        if c['nn'] and c['col'] not in pk: attrs.append('not null')
        if c['col'] in uniq1: attrs.append('unique')
        a = f" [{', '.join(attrs)}]" if attrs else ''
        lines.append(f"  {c['col']} {corto(c['tipo'])}{a}")
    multi = [k for k in cons if (k['tipo'] == 'p' and len(k['cols']) > 1) or (k['tipo'] == 'u' and len(k['cols']) > 1)]
    if multi:
        lines.append('  indexes {')
        for k in multi:
            lines.append(f"    ({', '.join(k['cols'])}) [{'pk' if k['tipo'] == 'p' else 'unique'}]")
        lines.append('  }')
    if t['comentario']:
        lines.append(f"  Note: '{t['comentario'].replace(chr(39), '')}'")
    lines.append('}')
    lines.append('')
    for k in cons:
        if k['tipo'] == 'f':
            src = ', '.join(k['cols']); dst = ', '.join(k['refcols'])
            if len(k['cols']) > 1:
                refs.append(f"Ref: {t['tabla']}.({src}) > {k['ref']}.({dst})")
            else:
                refs.append(f"Ref: {t['tabla']}.{src} > {k['ref']}.{dst}")
lines += refs
with open(os.path.join(OUT, 'modelo.dbml'), 'w') as f:
    f.write('\n'.join(lines) + '\n')
print('tablas', len(data), 'refs', len(refs))
