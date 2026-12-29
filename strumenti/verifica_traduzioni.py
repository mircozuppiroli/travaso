#!/usr/bin/env python3
"""Controlla i testi di Travaso: ogni Tr('...') deve avere l'inglese in utesti_en.pas,
con gli stessi segnaposto (%d, %s, %.0f) e gli stessi spazi ai bordi; e segnala i testi
italiani rimasti fuori da Tr. Uso: python3 strumenti/verifica_traduzioni.py"""
import re
def gruppi(t):
    """Gruppi di testi 'a' + 'b' nel codice, fuori dai commenti: (inizio, fine, valore)."""
    out=[];i=0;n=len(t);cur=None
    while i<n:
        c=t[i]
        if c=='{': i=t.index('}',i)+1; cur=None if t[i-1]=='}' and False else cur; 
        elif t.startswith('//',i): i=t.find('\n',i); i=n if i<0 else i
        elif c=="'":
            j=i+1
            while True:
                j=t.index("'",j)
                if t[j+1:j+2]=="'": j+=2; continue
                break
            v=t[i+1:j].replace("''","'"); e=j+1
            hashdopo=t[e:e+1]=='#'; hashprima=i>0 and re.search(r"#\$?[0-9A-Fa-f]+$",t[max(0,i-5):i]) is not None
            if out and out[-1][3] and not hashprima and re.fullmatch(r"\s*\+\s*",t[out[-1][1]:i]):
                a=out.pop(); out.append((a[0],e,a[2]+v,not hashdopo,a[4]))
            else: out.append((i,e,v,not hashdopo,hashprima))
            i=e
        else: i+=1
    return [(a,b,v,(not f) or h) for a,b,v,f,h in out]
import sys, glob, os
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P=re.compile(r"%[-.0-9]*[dsf]")
def leggi(f): return open(f,encoding='utf-8').read()
E=re.findall(r"\(It: ('(?:[^']|'')*');\s*En: ('(?:[^']|'')*')\)",leggi('utesti_en.pas'))
un=lambda x:x[1:-1].replace("''","'")
T={un(a):un(b) for a,b in E}; errori=0; usati=set()
def dice(*a):
    global errori; errori+=1; print(*a)
if len(T)!=len(E): dice('testi doppi nella tabella')
if 'array[0..%d]'%(len(E)-1) not in leggi('utesti_en.pas'): dice('la misura della tabella non torna:',len(E),'testi')
for a,b in T.items():
    if P.findall(a)!=P.findall(b): dice('segnaposto diversi:',a)
    if (a[:1]==' ',a[-1:]==' ')!=(b[:1]==' ',b[-1:]==' ') and not b.startswith((',','.',' any','” ')) and not a.startswith(':'): dice('spazi diversi:',repr(a),repr(b))
IT=re.compile(r"[àèéìòù«»]|(^| )(il|la|lo|le|gli|un|una|di|per|con|non|si|del|al|sul|nel|che|questo|ti)( |$)")
for f in sorted(glob.glob('*.pas'))+['travaso.lpr']:
    if f in ('utesti_en.pas','ulingua.pas','uaspetto.pas','uia.pas'): continue
    t=leggi(f)
    for a,b,v,h in gruppi(t):
        prima=t[:a]; riga='%s:%d'%(f,prima.count('\n')+1)
        if v in T: usati.add(v)
        if prima.endswith('Tr('):
            if v not in T: dice('manca l\'inglese',riga,repr(v))
        elif v not in T and len(v)>2 and IT.search(v) and not re.search(r"[$/\\]|^#|^;|select |^\(It",v): dice('fuori da Tr',riga,repr(v))
        elif v in T and not re.search(r"(Nome|Testo|Frase|Rete|Rotto|Avviso|Consiglio)\s*[:=]\s*$|Sintomi: array[^;]*$",prima) and len(v)>3: dice('non tradotto qui',riga,repr(v))
for a in T:
    if a not in usati: dice('non serve piu\':',repr(a))
print('testi:',len(T),'problemi:',errori); sys.exit(errori>0)
