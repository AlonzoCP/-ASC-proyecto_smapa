#!/bin/bash
# =============================================================
# SMAPA - Cuenta los registros de las tablas principales
# Sirve para comparar el antes y el después de una restauración.
# =============================================================
source /usr/local/lib/smapa/comun.sh
trap - ERR

mysql "${CONEXION[@]}" -N "$BD" -e "
SELECT 'clientes', COUNT(*) FROM clientes UNION ALL
SELECT 'cuentas',  COUNT(*) FROM cuentas  UNION ALL
SELECT 'lecturas', COUNT(*) FROM lecturas UNION ALL
SELECT 'facturas', COUNT(*) FROM facturas UNION ALL
SELECT 'tickets',  COUNT(*) FROM tickets  UNION ALL
SELECT 'usuarios', COUNT(*) FROM users" 2>/dev/null || echo "sin-base 0"
