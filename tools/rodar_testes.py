#!/usr/bin/env python3
"""Roda os testes do jogo com um único comando, sem tocar nos dados do jogador.

    python tools/rodar_testes.py            # os testes do guia e do Bosque
    python tools/rodar_testes.py --todos    # todos os tests/*.gd, com limite de tempo
    GODOT=caminho/do/godot python tools/rodar_testes.py

Cada teste roda sem janela, com uma pasta de dados temporária. Em --todos,
"tempo esgotado" costuma ser teste antigo que pede janela ou argumentos: ele
é listado à parte e não conta como falha. Resultado automático não substitui
uma criança jogando nem o aparelho de verdade.

O import inicial mexe em metadados (.import) e cria .uid: desfaça antes de
commitar, como pede o CLAUDE.md.
"""
import glob, os, subprocess, sys, tempfile, time

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GUIA = ["arcade_v074", "sequencia_v061", "armas_v062", "campanha_v044",
        "refino_v075", "tarefas_v076", "fluidez_v077", "golpes_extra_v077", "lencois_v060", "bosque_v032"]
LIMITE = {"bosque_v032": 600}


def rodar(godot, nome, ambiente, limite):
    comando = [godot, "--headless", "--fixed-fps", "60", "--path", RAIZ,
               "--script", "res://tests/%s.gd" % nome]
    inicio = time.time()
    try:
        saida = subprocess.run(comando, env=ambiente, capture_output=True, text=True,
                               timeout=limite, errors="replace")
    except subprocess.TimeoutExpired:
        return "tempo", time.time() - inicio, ""
    texto = saida.stdout + saida.stderr
    ruim = saida.returncode != 0 or "SCRIPT ERROR" in texto or "FALHA" in texto
    return ("falhou" if ruim else "ok"), time.time() - inicio, texto


def main():
    godot = os.environ.get("GODOT", "godot")
    todos = "--todos" in sys.argv
    nomes = GUIA
    if todos:
        nomes = sorted(os.path.basename(f)[:-3] for f in glob.glob(os.path.join(RAIZ, "tests", "*.gd")))
    with tempfile.TemporaryDirectory(prefix="mfa-") as dados:
        ambiente = dict(os.environ, APPDATA=dados, XDG_DATA_HOME=dados, HOME=os.environ.get("HOME", dados))
        subprocess.run([godot, "--headless", "--import", "--path", RAIZ], env=ambiente,
                       capture_output=True, timeout=900)
        placar = {"ok": [], "falhou": [], "tempo": []}
        for nome in nomes:
            estado, segundos, texto = rodar(godot, nome, ambiente, LIMITE.get(nome, 150))
            placar[estado].append(nome)
            print("%-7s %5.0fs  %s" % (estado, segundos, nome), flush=True)
            if estado == "falhou":
                for linha in [l for l in texto.splitlines() if "FALHA" in l or "ERROR" in l][:6]:
                    print("          " + linha[:150])
    print("\n%d ok, %d falharam, %d com tempo esgotado" % tuple(len(placar[k]) for k in ("ok", "falhou", "tempo")))
    if placar["tempo"]:
        print("Tempo esgotado: " + ", ".join(placar["tempo"]))
    sys.exit(1 if placar["falhou"] or (placar["tempo"] and not todos) else 0)


if __name__ == "__main__":
    main()
