"""Genera los diagramas relacionales (PNG) a partir de tablas.json."""
import json, subprocess, sys, os

BASE = sys.argv[1] if len(sys.argv) > 1 else '.'
data = {t['tabla']: t for t in json.load(open(os.path.join(BASE, 'tablas.json')))}
GREEN = '#2E7D5B'
GRUPOS = {
    'relacional_v1_nucleo': ['consultorios', 'horarios_atencion', 'usuarios', 'administradores', 'nutriologos', 'refresh_tokens',
                             'pacientes', 'consentimientos_privacidad', 'niveles_actividad', 'expedientes', 'alergias_paciente',
                             'citas', 'consultas', 'mediciones', 'bitacora_accesos'],
    'relacional_v2_nutricional': ['grupos_alimento', 'subgrupos_alimento', 'unidades_medida', 'alimentos', 'tiempos_comida',
                                  'planes_alimentacion', 'distribucion_equivalentes', 'menu_alimentos'],
    'relacional_v3_app_suscripciones': ['invitaciones', 'registros_progreso', 'dispositivos_push', 'notificaciones',
                                        'planes_suscripcion', 'suscripciones'],
}

def corto(t):
    for a, b in [('character varying', 'varchar'), ('timestamp with time zone', 'timestamptz'),
                 ('time without time zone', 'time'), ('character', 'char')]:
        t = t.replace(a, b)
    return t

def esc(s):
    return s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')

def claves(t):
    cons = t['restricciones'] or []
    marca = {c['col']: [] for c in t['columnas']}
    for k in cons:
        tag = {'p': 'PK', 'f': 'FK', 'u': 'UQ'}[k['tipo']]
        if k['tipo'] == 'u' and len(k['cols']) > 1:
            continue
        for c in k['cols']:
            if tag not in marca[c]:
                marca[c].append(tag)
    return marca

def etiqueta(t):
    marca = claves(t)
    filas = [f'<TR><TD COLSPAN="3" BGCOLOR="{GREEN}"><FONT COLOR="white"><B>{t["tabla"]}</B></FONT></TD></TR>']
    for c in t['columnas']:
        k = ','.join(marca[c['col']])
        nombre = f'<U>{c["col"]}</U>' if 'PK' in marca[c['col']] else c['col']
        tipo = esc(corto(c['tipo'])) + (' NN' if c['nn'] else '') + (' GEN' if c['gen'] and not c['ident'] else '')
        filas.append(f'<TR><TD ALIGN="LEFT">{('<B>' + k + '</B>') if k else ' '}</TD><TD ALIGN="LEFT">{nombre}</TD><TD ALIGN="LEFT"><FONT COLOR="#555555">{tipo}</FONT></TD></TR>')
    return '<<TABLE BORDER="1" CELLBORDER="0" CELLSPACING="0" CELLPADDING="3" COLOR="#2E7D5B" BGCOLOR="white">' + ''.join(filas) + '</TABLE>>'

def stub(n):
    return f'<<TABLE BORDER="1" CELLBORDER="0" CELLPADDING="5" STYLE="dashed" COLOR="#777777" BGCOLOR="#F4F4F4"><TR><TD><I>{n}</I></TD></TR></TABLE>>'

for nombre, tablas in GRUPOS.items():
    dot = ['digraph G {', 'graph[rankdir=BT, nodesep=0.3, ranksep=0.5, dpi=170, bgcolor=white, pad=0.2];',
           'node[shape=plaintext, fontname="Liberation Sans", fontsize=12];', 'edge[color="#444444", dir=both, arrowsize=0.9];']
    externas = set()
    aristas = []
    for n in tablas:
        t = data[n]
        cons = t['restricciones'] or []
        unicos = [set(k['cols']) for k in cons if k['tipo'] in ('p', 'u')]
        nulos = {c['col']: not c['nn'] and not c['gen'] for c in t['columnas']}
        for k in cons:
            if k['tipo'] != 'f':
                continue
            ref = k['ref']
            # Las FK de solo-consultorio redundantes con una compuesta no se dibujan
            if ref == 'consultorios' and any(kk['tipo'] == 'f' and 'consultorio_id' in kk['cols'] and len(kk['cols']) > 1 for kk in cons):
                continue
            uno = any(set(k['cols']) >= u for u in unicos)
            opcional = any(nulos[c] for c in k['cols'])
            cola = ('tee' if uno else 'crow') + ('odot' if opcional else 'tee')
            aristas.append(f'{n} -> {ref} [arrowtail={cola}, arrowhead=teetee];')
            if ref not in tablas:
                externas.add(ref)
    for n in tablas:
        dot.append(f'{n} [label={etiqueta(data[n])}];')
    for e in sorted(externas):
        dot.append(f'{e} [label={stub(e)}];')
    dot += sorted(set(aristas)) + ['}']
    p = os.path.join(BASE, nombre + '.dot')
    open(p, 'w').write('\n'.join(dot))
    subprocess.run(['dot', '-Tpng', p, '-o', os.path.join(BASE, nombre + '.png')], check=True)
    os.remove(p)
    print('ok', nombre)
