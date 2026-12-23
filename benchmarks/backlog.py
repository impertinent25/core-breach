"""Gera benchmarks/backlog.md a partir de benchmarks/historico.jsonl.

Cada resultado é comparado com o anterior de mesma máquina, mesma cena e mesma
configuração. Só entra no backlog o que piorou além da tolerância.

    python3 benchmarks/backlog.py [historico.jsonl] [backlog.md] [--tolerancia=10]
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MEDIDAS = ["p50_ms", "p90_ms", "p99_ms"]


def chave(r):
    m = r.get("maquina", {})
    return (
        m.get("sistema"), m.get("processador"), m.get("placa"),
        m.get("renderizador"), m.get("janela"), r.get("cena"),
        r.get("vsync"), r.get("duracao_s"),
    )


def ler(caminho):
    with open(caminho, encoding="utf-8") as f:
        return [json.loads(l) for l in f if l.strip()]


def piorados(historico, tolerancia):
    anterior = {}
    itens = []
    for r in historico:
        k = chave(r)
        atual = r["resultado"]
        if k in anterior:
            ant = anterior[k]["resultado"]
            for medida in MEDIDAS:
                a, b = ant[medida], atual[medida]
                piora = (b - a) / a * 100 if a > 0 else 0
                if piora > tolerancia and (b - a) > 0.5:
                    itens.append({
                        "data": r["data"], "versao": r["versao"],
                        "anterior_versao": anterior[k]["versao"],
                        "maquina": r["maquina"], "cena": r.get("cena"),
                        "medida": medida, "de": a, "para": b, "piora": piora,
                    })
        anterior[k] = r
    return itens


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    tolerancia = 10.0
    for a in sys.argv[1:]:
        if a.startswith("--tolerancia="):
            tolerancia = float(a.split("=", 1)[1])
    entrada = args[0] if args else os.path.join(HERE, "historico.jsonl")
    saida = args[1] if len(args) > 1 else os.path.join(HERE, "backlog.md")
    historico = ler(entrada)
    itens = piorados(historico, tolerancia)
    linhas = [
        "# Backlog de desempenho",
        "",
        "Só entra aqui o que piorou em relação ao resultado anterior comparável",
        "(mesma máquina, cena e configuração) acima de %.0f%% e 0,5 ms." % tolerancia,
        "Histórico completo: `benchmarks/historico.jsonl`. Resultados: %d." % len(historico),
        "",
    ]
    if not itens:
        linhas.append("Nada piorou acima da tolerância.")
    else:
        linhas += ["| Data | Versão (antes → depois) | Máquina | Cena | Medida | Antes | Depois | Piora |",
                   "|---|---|---|---|---|---|---|---|"]
        for i in itens:
            m = i["maquina"]
            linhas.append("| %s | %s → %s | %s, %s | %s | %s | %.2f ms | %.2f ms | +%.0f%% |" % (
                i["data"], i["anterior_versao"], i["versao"], m.get("sistema"), m.get("placa") or "sem placa",
                i["cena"], i["medida"], i["de"], i["para"], i["piora"]))
    with open(saida, "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")
    print("Backlog: %d item(ns) em %s" % (len(itens), saida))


if __name__ == "__main__":
    main()
