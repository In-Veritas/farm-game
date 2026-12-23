#!/usr/bin/env python3
"""Compila o Farm Game para o navegador com pas2js.

O jogo espera (delay, ReadKey) como num terminal. No navegador isso tem que
ser async/await, senao a pagina trava. Este script le farmgame.lpr, descobre
quais rotinas esperam (direta ou indiretamente), marca essas como `async` e
poe `await(...)` em cada chamada. O fonte original continua sendo o unico
lugar onde o jogo e escrito.

Uso:
    python3 web/build.py [--pas2js CAMINHO] [--out DIR]
"""
import argparse
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

# rotinas da web/crt.pas que sao async
CRT_ASYNC = {'delay', 'readkey'}

TOKEN = re.compile(r"""
    (?P<string>'(?:[^']|'')*')
  | (?P<comment>\{[^}]*\}|\(\*.*?\*\)|//[^\n]*)
  | (?P<ident>[A-Za-z_][A-Za-z0-9_]*)
  | (?P<space>\s+)
  | (?P<assign>:=)
  | (?P<other>.)
""", re.S | re.X)


def tokenize(src):
    toks = []
    for m in TOKEN.finditer(src):
        toks.append([m.lastgroup, m.group()])
    return toks


def sig(toks, i, step):
    """indice do proximo token significativo (sem espaco/comentario)."""
    i += step
    while 0 <= i < len(toks) and toks[i][0] in ('space', 'comment'):
        i += step
    return i


def low(t):
    return t[1].lower() if t[0] == 'ident' else None


def find_routines(toks):
    """Lista de rotinas: nome, indice do ';' que fecha o cabecalho,
    se e forward, e o intervalo do corpo (begin..end)."""
    out = []
    i = 0
    n = len(toks)
    while i < n:
        if low(toks[i]) in ('procedure', 'function'):
            # ignora tipos procedurais: "procedure" depois de '=' ou ':'
            p = sig(toks, i, -1)
            if p >= 0 and toks[p][1] in ('=', ':'):
                i += 1
                continue
            j = sig(toks, i, 1)
            name = low(toks[j])
            # fim do cabecalho: ';' fora de parenteses
            depth = 0
            k = j
            while k < n:
                t = toks[k][1]
                if t == '(':
                    depth += 1
                elif t == ')':
                    depth -= 1
                elif t == ';' and depth == 0:
                    break
                k += 1
            head_end = k
            # modificadores (forward; async; ...)
            forward = False
            m = sig(toks, k, 1)
            while m < n and low(toks[m]) in ('forward', 'async', 'overload', 'inline'):
                if low(toks[m]) == 'forward':
                    forward = True
                m = sig(toks, sig(toks, m, 1), 1)   # pula o modificador e seu ';'
            body = None
            if not forward:
                # corpo: primeiro 'begin' depois do cabecalho, ate o 'end' que fecha
                b = head_end
                while b < n and low(toks[b]) != 'begin':
                    if low(toks[b]) in ('procedure', 'function'):
                        break
                    b += 1
                if b < n and low(toks[b]) == 'begin':
                    depth = 0
                    e = b
                    while e < n:
                        w = low(toks[e])
                        if w in ('begin', 'case', 'try', 'asm'):
                            depth += 1
                        elif w == 'end':
                            depth -= 1
                            if depth == 0:
                                break
                        e += 1
                    body = (b, e)
            out.append({'name': name, 'head_end': head_end, 'forward': forward, 'body': body})
            i = head_end + 1
        else:
            i += 1
    return out


def make_async(src):
    toks = tokenize(src)
    routines = find_routines(toks)
    bodies = {}
    for r in routines:
        if r['body']:
            b, e = r['body']
            bodies[r['name']] = {low(t) for t in toks[b:e] if t[0] == 'ident'}

    # quem espera: fecho transitivo a partir de delay/readkey
    asyncs = set(CRT_ASYNC)
    changed = True
    while changed:
        changed = False
        for name, calls in bodies.items():
            if name not in asyncs and calls & asyncs:
                asyncs.add(name)
                changed = True
    # o bloco principal (begin run; end.) nao fica dentro de nenhuma rotina,
    # entao a chamada de run nao recebe await: ela so dispara o jogo.

    # await nas chamadas, dentro dos corpos
    inserts = {}  # indice do token -> texto a inserir antes / depois
    for r in routines:
        if not r['body']:
            continue
        b, e = r['body']
        k = b
        while k < e:
            name = low(toks[k])
            if name in asyncs:
                prev = sig(toks, k, -1)
                nxt = sig(toks, k, 1)
                is_result = toks[nxt][0] == 'assign'          # readinput:=s
                is_member = toks[prev][1] == '.'
                if not is_result and not is_member:
                    end = k
                    if toks[nxt][1] == '(':
                        depth = 0
                        end = nxt
                        while end < e:
                            if toks[end][1] == '(':
                                depth += 1
                            elif toks[end][1] == ')':
                                depth -= 1
                                if depth == 0:
                                    break
                            end += 1
                    inserts.setdefault(k, ['', ''])[0] += 'await('
                    inserts.setdefault(end, ['', ''])[1] += ')'
            k += 1

    # 'async;' depois do cabecalho de cada rotina que espera
    for r in routines:
        if r['name'] in asyncs and r['name'] not in CRT_ASYNC:
            inserts.setdefault(r['head_end'], ['', ''])[1] += ' async;'

    out = []
    for i, t in enumerate(toks):
        before, after = inserts.get(i, ['', ''])
        out.append(before + t[1] + after)
    return ''.join(out), sorted(asyncs - CRT_ASYNC)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--pas2js', default=shutil.which('pas2js') or 'pas2js')
    ap.add_argument('--out', default=os.path.join(HERE, 'dist'))
    args = ap.parse_args()

    src = open(os.path.join(ROOT, 'farmgame.lpr'), encoding='latin-1').read()
    web_src, asyncs = make_async(src)
    build = os.path.join(HERE, 'build')
    os.makedirs(build, exist_ok=True)
    os.makedirs(args.out, exist_ok=True)
    lpr = os.path.join(build, 'farmgame.lpr')
    open(lpr, 'w', encoding='latin-1').write(web_src)
    print('async:', ', '.join(asyncs))

    cmd = [args.pas2js, '-Tbrowser', '-Jc', '-Jirtl.js', '-O1', '-vew',
           '-Fu' + HERE, '-FU' + build, '-o' + os.path.join(args.out, 'farmgame.js'), lpr]
    r = subprocess.run(cmd, capture_output=True, text=True)
    sys.stdout.write('\n'.join(l for l in r.stdout.splitlines()
                               if 'Error' in l or 'Fatal' in l or 'Warning' in l and 'rtl' not in l) + '\n')
    if r.returncode != 0:
        sys.exit(r.returncode)
    for f in ('index.html', 'farmgame.css'):
        shutil.copy(os.path.join(HERE, f), os.path.join(args.out, f))
    print('ok ->', args.out)


if __name__ == '__main__':
    main()
