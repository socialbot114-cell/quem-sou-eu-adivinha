"""Respostas conferidas pessoa por pessoa (docs/content/waves/v140/curado/*.txt), usadas por wave140_build.py.

Cada arquivo: categoria, legenda código=atributo, "todos:" (código que vale sim por padrão) e uma linha por pessoa:
  Nome|códigos      código = sim; código? = não sei; código- = não (contra o padrão "todos"); o resto é não
Depois de "= antigos" vêm as pessoas que já estavam no jogo: só recebem as perguntas que ainda não tinham.
"""
from __future__ import annotations

from pathlib import Path

FOLDER = Path(__file__).resolve().parents[1] / "docs/content/waves/v140/curado"
WEIGHTS = ("animal_menos_30g", "animal_menos_300g", "animal_menos_3kg", "animal_menos_30kg", "animal_menos_100kg")


def load() -> dict[str, dict]:
    """categoria -> {"codes": {código: atributo}, "new": {nome: {atributo: valor}}, "old": {...}}"""
    out = {}
    for path in sorted(FOLDER.glob("*.txt")):
        category, codes, default, target = None, {}, set(), "new"
        data: dict[str, dict] = {"new": {}, "old": {}}
        for raw in path.read_text(encoding="utf-8").splitlines():
            line = raw.strip()
            if not line:
                continue
            if line.startswith("# todos:"):
                default = set(line.split(":", 1)[1].split())
            elif line.startswith("#") and category is None:
                category = line[1:].strip()
            elif line.startswith("#"):
                codes = dict(part.split("=", 1) for part in line[1:].split())
                codes = {c: a for c, a in codes.items()}
            elif line.startswith("="):
                target = "old"
            else:
                name, _, tags = line.partition("|")
                values = {a: int(c in default) for c, a in codes.items()}
                digits = [t for t in tags.split() if t[0].isdigit()]
                if category == "Animais" and target == "new":
                    level = int(min(digits)[0])
                    for i, attr in enumerate(WEIGHTS):
                        values[attr] = int(i >= level)
                    for d in digits:  # peso na fronteira: a faixa de cima fica "não sei"
                        if d.endswith("?") and int(d[0]) < len(WEIGHTS):
                            values[WEIGHTS[int(d[0])]] = 0.5
                for tag in tags.split():
                    if tag[0].isdigit():
                        continue
                    code = tag[0]
                    if code not in codes or tag[1:] not in ("", "?", "-"):
                        raise SystemExit(f"{path.name}: código inválido {tag!r} em {name}")
                    values[codes[code]] = {"": 1, "?": 0.5, "-": 0}[tag[1:]]
                if name in data[target]:
                    raise SystemExit(f"{path.name}: {name} repetido")
                data[target][name] = values
        out[category] = {"codes": codes, **data}
    return out


if __name__ == "__main__":
    for category, data in load().items():
        print(category, len(data["new"]), "novos,", len(data["old"]), "antigos,", len(data["codes"]), "perguntas")
