"""Demostración para la defensa: casos típicos evaluados por el servicio EN
EJECUCIÓN (por HTTP, igual que lo llama "lecturas"), comparados con la regla
anterior (más del doble o menos del 30 % del promedio).

    docker compose exec ai-service python -m app.demo
"""
import json
import urllib.request

from app import modelo as M

URL = "http://127.0.0.1:8000/v1/consumo/evaluar"

INVIERNO = [(14, 5), (13, 6), (12, 7), (13, 8), (14, 9), (15, 10)]
ANUAL = [(20, 12), (19, 1), (17, 2), (15, 3), (14, 4), (13, 5), (12, 6), (13, 7), (14, 8), (15, 9), (16, 10)]

CASOS = [
    ("Hogar en invierno, consumo habitual", 13, 7, INVIERNO),
    ("Verano: sube por riego (hist. de invierno)", 28, 1, INVIERNO),
    ("Fuga: el triple de lo habitual", 48, 11, ANUAL),
    ("Medidor detenido: casi cero", 1, 11, ANUAL),
    ("Medidor nuevo, sin historial, normal", 18, 11, []),
    ("Medidor nuevo, sin historial, fuga", 70, 11, []),
]


def consultar(consumo, mes, historial):
    cuerpo = json.dumps({"consumo": consumo, "mes": mes,
                         "historial": [{"consumo": c, "mes": m} for c, m in historial]}).encode()
    req = urllib.request.Request(URL, data=cuerpo, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=5) as r:
        return json.loads(r.read())


def main():
    info = json.loads(urllib.request.urlopen("http://127.0.0.1:8000/v1/modelo", timeout=5).read())
    print(f"Modelo: {info['modelo']} - {info['algoritmo']}\n")
    print(f"{'Caso':45} {'m³':>4}  {'Regla anterior':15} {'IA':8} {'Puntaje':>7}  Rango normal")
    print("-" * 105)
    for nombre, consumo, mes, historial in CASOS:
        r = consultar(consumo, mes, historial)
        regla = "ATÍPICO" if M.regla_anterior(consumo, historial) else "normal"
        ia = r["tipo"].upper() if r["es_atipica"] else "normal"
        rango = f"{r['rango_normal'][0]}–{r['rango_normal'][1]} m³"
        marca = "  <- difieren" if (regla != "normal") != r["es_atipica"] else ""
        print(f"{nombre:45} {consumo:>4}  {regla:15} {ia:8} {r['puntaje']:>7.2f}  {rango}{marca}")
    print("\nMotivo que ve el operador en el caso de la fuga:")
    print("  " + consultar(48, 11, ANUAL)["motivo"])


if __name__ == "__main__":
    main()
