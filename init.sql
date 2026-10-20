SET FOREIGN_KEY_CHECKS = 0;
SET UNIQUE_CHECKS = 0;

-- Datos demo para vm-db1.
-- Las claves 101-120 (clientes, cuentas y medidores) y 101-104 (usuarios)
-- se mantienen separadas de los datos creados por el seeder de Laravel.
-- Contraseña de las cuentas demo: Demo2026!Smapa

INSERT IGNORE INTO users
    (id, nombre, apellido, email, password, rol, departamento, estado, ultimo_acceso, created_at, updated_at)
VALUES
    (101, 'Camila', 'Rojas', 'camila.rojas.demo@smapa.cl', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', 'Trabajador', 'Atención al Cliente', 1, '2026-10-05 17:42:00', NOW(), NOW()),
    (102, 'Diego', 'Contreras', 'diego.contreras.demo@smapa.cl', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', 'Trabajador', 'Lecturas y Terreno', 1, '2026-10-06 08:15:00', NOW(), NOW()),
    (103, 'Valentina', 'Muñoz', 'valentina.munoz.demo@smapa.cl', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', 'Trabajador', 'Facturación y Recaudación', 1, '2026-10-05 16:58:00', NOW(), NOW()),
    (104, 'Rodrigo', 'Sanhueza', 'rodrigo.sanhueza.demo@smapa.cl', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', 'Trabajador', 'Operaciones y Redes', 1, '2026-10-06 07:50:00', NOW(), NOW());

INSERT IGNORE INTO clientes
    (id, rut, nombre, apellido_paterno, apellido_materno, email, password, telefono, direccion, comuna, estado, fecha_registro, created_at, updated_at)
VALUES
    (101, '15432876-5', 'Alejandra', 'Fuentes', 'Mardones', 'alejandra.fuentes.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234501', 'Av. 5 de Abril 1842', 'Maipú', 1, '2026-01-12 10:20:00', NOW(), NOW()),
    (102, '16789432-1', 'Benjamín', 'Araya', 'Sepúlveda', 'benjamin.araya.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234502', 'Pasaje Las Araucarias 736', 'Maipú', 1, '2026-01-18 09:05:00', NOW(), NOW()),
    (103, '18345679-8', 'Carolina', 'Vera', 'Pinto', 'carolina.vera.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234503', 'Av. Tres Poniente 2210', 'Maipú', 1, '2026-02-03 14:40:00', NOW(), NOW()),
    (104, '12987654-3', 'Daniel', 'Castillo', 'Bravo', 'daniel.castillo.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234504', 'Calle El Conquistador 965', 'Maipú', 1, '2026-02-15 11:10:00', NOW(), NOW()),
    (105, '20123456-7', 'Elisa', 'Navarro', 'Godoy', 'elisa.navarro.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234505', 'Av. Las Naciones 410', 'Maipú', 1, '2026-02-21 16:25:00', NOW(), NOW()),
    (106, '14567890-2', 'Felipe', 'Carrasco', 'Leiva', 'felipe.carrasco.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234506', 'Los Profesores 1533', 'Maipú', 1, '2026-03-01 08:55:00', NOW(), NOW()),
    (107, '17654321-9', 'Gabriela', 'Soto', 'Valdés', 'gabriela.soto.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234507', 'Av. El Abrazo 2781', 'Maipú', 1, '2026-03-09 12:35:00', NOW(), NOW()),
    (108, '19876543-6', 'Héctor', 'Poblete', 'Jara', 'hector.poblete.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234508', 'Calle Alberto Llona 122', 'Maipú', 1, '2026-03-17 10:45:00', NOW(), NOW()),
    (109, '11223344-5', 'Ingrid', 'Gutiérrez', 'Pavez', 'ingrid.gutierrez.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234509', 'Av. Los Presidentes 890', 'Maipú', 1, '2026-03-24 15:15:00', NOW(), NOW()),
    (110, '15678901-4', 'Javier', 'Bustos', 'Escobar', 'javier.bustos.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234510', 'Pasaje El Molino 564', 'Maipú', 1, '2026-04-02 09:30:00', NOW(), NOW()),
    (111, '18901234-0', 'Karla', 'Molina', 'Henríquez', 'karla.molina.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234511', 'Av. Parque Central 1435', 'Maipú', 1, '2026-04-08 13:20:00', NOW(), NOW()),
    (112, '13456789-1', 'Luis', 'Espinoza', 'Mora', 'luis.espinoza.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234512', 'Calle Las Parcelas 2044', 'Maipú', 1, '2026-04-16 17:05:00', NOW(), NOW()),
    (113, '16789012-8', 'Marcela', 'Tapia', 'Reyes', 'marcela.tapia.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234513', 'Av. Vicuña Mackenna 315', 'Maipú', 1, '2026-04-23 11:40:00', NOW(), NOW()),
    (114, '22334455-2', 'Nicolás', 'Parra', 'Zamora', 'nicolas.parra.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234514', 'Los Jardines 1778', 'Maipú', 1, '2026-05-02 08:15:00', NOW(), NOW()),
    (115, '14561234-9', 'Olga', 'San Martín', 'Riquelme', 'olga.sanmartin.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234515', 'Av. Las Parcelas 101', 'Maipú', 1, '2026-05-10 14:55:00', NOW(), NOW()),
    (116, '17890123-7', 'Pablo', 'Cáceres', 'Donoso', 'pablo.caceres.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234516', 'Calle Los Álamos 620', 'Maipú', 1, '2026-05-19 10:05:00', NOW(), NOW()),
    (117, '19876510-3', 'Patricia', 'León', 'Becerra', 'patricia.leon.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234517', 'Av. Segunda Transversal 2430', 'Maipú', 1, '2026-06-01 16:30:00', NOW(), NOW()),
    (118, '12345098-6', 'René', 'Valenzuela', 'Quezada', 'rene.valenzuela.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234518', 'Pasaje Los Nogales 88', 'Maipú', 1, '2026-06-12 12:10:00', NOW(), NOW()),
    (119, '21234567-4', 'Sofía', 'Miranda', 'Olivares', 'sofia.miranda.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234519', 'Av. Tres Poniente 3421', 'Maipú', 1, '2026-06-25 09:45:00', NOW(), NOW()),
    (120, '15432109-2', 'Tomás', 'Orellana', 'Peña', 'tomas.orellana.demo@gmail.com', '$2y$10$Hn8M10FEPQmcozjqAm4zk.p9gYatPcLXDgLCqpdWNPcGh1GO7EdD6', '+56961234520', 'Calle Las Naciones 1880', 'Maipú', 1, '2026-07-03 15:50:00', NOW(), NOW());

INSERT IGNORE INTO cuentas
    (id, cliente_id, numero_cuenta, direccion_servicio, comuna, tipo_servicio, saldo_actual, saldo_vencido, estado, fecha_alta, created_at, updated_at)
VALUES
    (101, 101, 'CTA-DEMO-0101', 'Av. 5 de Abril 1842', 'Maipú', 'Residencial', 0.00, 0.00, 'Activa', '2026-01-12', NOW(), NOW()),
    (102, 102, 'CTA-DEMO-0102', 'Pasaje Las Araucarias 736', 'Maipú', 'Residencial', 21420.00, 0.00, 'Activa', '2026-01-18', NOW(), NOW()),
    (103, 103, 'CTA-DEMO-0103', 'Av. Tres Poniente 2210', 'Maipú', 'Residencial', 0.00, 0.00, 'Activa', '2026-02-03', NOW(), NOW()),
    (104, 104, 'CTA-DEMO-0104', 'Calle El Conquistador 965', 'Maipú', 'Residencial', 38990.00, 38990.00, 'Activa', '2026-02-15', NOW(), NOW()),
    (105, 105, 'CTA-DEMO-0105', 'Av. Las Naciones 410', 'Maipú', 'Comercial', 0.00, 0.00, 'Activa', '2026-02-21', NOW(), NOW()),
    (106, 106, 'CTA-DEMO-0106', 'Los Profesores 1533', 'Maipú', 'Residencial', 22950.00, 0.00, 'Activa', '2026-03-01', NOW(), NOW()),
    (107, 107, 'CTA-DEMO-0107', 'Av. El Abrazo 2781', 'Maipú', 'Residencial', 0.00, 0.00, 'Activa', '2026-03-09', NOW(), NOW()),
    (108, 108, 'CTA-DEMO-0108', 'Calle Alberto Llona 122', 'Maipú', 'Residencial', 41560.00, 41560.00, 'Activa', '2026-03-17', NOW(), NOW()),
    (109, 109, 'CTA-DEMO-0109', 'Av. Los Presidentes 890', 'Maipú', 'Residencial', 0.00, 0.00, 'Activa', '2026-03-24', NOW(), NOW()),
    (110, 110, 'CTA-DEMO-0110', 'Pasaje El Molino 564', 'Maipú', 'Residencial', 19680.00, 0.00, 'Activa', '2026-04-02', NOW(), NOW()),
    (111, 111, 'CTA-DEMO-0111', 'Av. Parque Central 1435', 'Maipú', 'Comercial', 0.00, 0.00, 'Activa', '2026-04-08', NOW(), NOW()),
    (112, 112, 'CTA-DEMO-0112', 'Calle Las Parcelas 2044', 'Maipú', 'Residencial', 27140.00, 0.00, 'Activa', '2026-04-16', NOW(), NOW()),
    (113, 113, 'CTA-DEMO-0113', 'Av. Vicuña Mackenna 315', 'Maipú', 'Residencial', 0.00, 0.00, 'Activa', '2026-04-23', NOW(), NOW()),
    (114, 114, 'CTA-DEMO-0114', 'Los Jardines 1778', 'Maipú', 'Residencial', 34820.00, 34820.00, 'Activa', '2026-05-02', NOW(), NOW()),
    (115, 115, 'CTA-DEMO-0115', 'Av. Las Parcelas 101', 'Maipú', 'Residencial', 0.00, 0.00, 'Activa', '2026-05-10', NOW(), NOW()),
    (116, 116, 'CTA-DEMO-0116', 'Calle Los Álamos 620', 'Maipú', 'Residencial', 23890.00, 0.00, 'Activa', '2026-05-19', NOW(), NOW()),
    (117, 117, 'CTA-DEMO-0117', 'Av. Segunda Transversal 2430', 'Maipú', 'Residencial', 0.00, 0.00, 'Activa', '2026-06-01', NOW(), NOW()),
    (118, 118, 'CTA-DEMO-0118', 'Pasaje Los Nogales 88', 'Maipú', 'Residencial', 30750.00, 0.00, 'Activa', '2026-06-12', NOW(), NOW()),
    (119, 119, 'CTA-DEMO-0119', 'Av. Tres Poniente 3421', 'Maipú', 'Residencial', 0.00, 0.00, 'Activa', '2026-06-25', NOW(), NOW()),
    (120, 120, 'CTA-DEMO-0120', 'Calle Las Naciones 1880', 'Maipú', 'Comercial', 45200.00, 45200.00, 'Activa', '2026-07-03', NOW(), NOW());

INSERT IGNORE INTO medidores
    (id, cuenta_id, numero_serie, marca, modelo, tipo, estado, fecha_instalacion, fecha_ultima_calibracion, lectura_inicial, lectura_actual, created_at, updated_at)
VALUES
    (101, 101, 'MED-DEMO-0101', 'Elster', 'V100', 'Domiciliario', 'Operativo', '2026-01-13', '2026-01-13', 0.00, 142.00, NOW(), NOW()),
    (102, 102, 'MED-DEMO-0102', 'Sappel', 'C401', 'Domiciliario', 'Operativo', '2026-01-19', '2026-01-19', 0.00, 168.00, NOW(), NOW()),
    (103, 103, 'MED-DEMO-0103', 'Elster', 'V100', 'Domiciliario', 'Operativo', '2026-02-04', '2026-02-04', 0.00, 126.00, NOW(), NOW()),
    (104, 104, 'MED-DEMO-0104', 'Itron', 'Aquadis+', 'Domiciliario', 'Operativo', '2026-02-16', '2026-02-16', 0.00, 205.00, NOW(), NOW()),
    (105, 105, 'MED-DEMO-0105', 'Sappel', 'C401', 'Comercial', 'Operativo', '2026-02-22', '2026-02-22', 0.00, 482.00, NOW(), NOW()),
    (106, 106, 'MED-DEMO-0106', 'Elster', 'V200', 'Domiciliario', 'Operativo', '2026-03-02', '2026-03-02', 0.00, 151.00, NOW(), NOW()),
    (107, 107, 'MED-DEMO-0107', 'Itron', 'Aquadis+', 'Domiciliario', 'Operativo', '2026-03-10', '2026-03-10', 0.00, 139.00, NOW(), NOW()),
    (108, 108, 'MED-DEMO-0108', 'Elster', 'V100', 'Domiciliario', 'Operativo', '2026-03-18', '2026-03-18', 0.00, 219.00, NOW(), NOW()),
    (109, 109, 'MED-DEMO-0109', 'Sappel', 'C401', 'Domiciliario', 'Operativo', '2026-03-25', '2026-03-25', 0.00, 131.00, NOW(), NOW()),
    (110, 110, 'MED-DEMO-0110', 'Elster', 'V100', 'Domiciliario', 'Operativo', '2026-04-03', '2026-04-03', 0.00, 158.00, NOW(), NOW()),
    (111, 111, 'MED-DEMO-0111', 'Itron', 'Aquadis+', 'Comercial', 'Operativo', '2026-04-09', '2026-04-09', 0.00, 397.00, NOW(), NOW()),
    (112, 112, 'MED-DEMO-0112', 'Elster', 'V200', 'Domiciliario', 'Operativo', '2026-04-17', '2026-04-17', 0.00, 176.00, NOW(), NOW()),
    (113, 113, 'MED-DEMO-0113', 'Sappel', 'C401', 'Domiciliario', 'Operativo', '2026-04-24', '2026-04-24', 0.00, 145.00, NOW(), NOW()),
    (114, 114, 'MED-DEMO-0114', 'Elster', 'V100', 'Domiciliario', 'Operativo', '2026-05-03', '2026-05-03', 0.00, 188.00, NOW(), NOW()),
    (115, 115, 'MED-DEMO-0115', 'Itron', 'Aquadis+', 'Domiciliario', 'Operativo', '2026-05-11', '2026-05-11', 0.00, 153.00, NOW(), NOW()),
    (116, 116, 'MED-DEMO-0116', 'Elster', 'V200', 'Domiciliario', 'Operativo', '2026-05-20', '2026-05-20', 0.00, 164.00, NOW(), NOW()),
    (117, 117, 'MED-DEMO-0117', 'Sappel', 'C401', 'Domiciliario', 'Operativo', '2026-06-02', '2026-06-02', 0.00, 137.00, NOW(), NOW()),
    (118, 118, 'MED-DEMO-0118', 'Elster', 'V100', 'Domiciliario', 'Operativo', '2026-06-13', '2026-06-13', 0.00, 181.00, NOW(), NOW()),
    (119, 119, 'MED-DEMO-0119', 'Itron', 'Aquadis+', 'Domiciliario', 'Operativo', '2026-06-26', '2026-06-26', 0.00, 149.00, NOW(), NOW()),
    (120, 120, 'MED-DEMO-0120', 'Elster', 'V200', 'Comercial', 'Operativo', '2026-07-04', '2026-07-04', 0.00, 436.00, NOW(), NOW());

INSERT IGNORE INTO lecturas
    (id, medidor_id, usuario_id, fecha_lectura, valor, consumo, tipo_lectura, origen, incidencia, observacion, estado_validacion, es_atipica, created_at, updated_at)
VALUES
    (101, 101, 102, '2026-09-05 08:10:00', 126.00, 18.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal en domicilio', 'Valida', 0, NOW(), NOW()),
    (102, 101, 102, '2026-10-04 08:12:00', 142.00, 16.00, 'Manual', 'Dispositivo Móvil', NULL, 'Medidor accesible', 'Valida', 0, NOW(), NOW()),
    (103, 102, 102, '2026-09-05 08:40:00', 150.00, 21.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (104, 102, 102, '2026-10-04 08:42:00', 168.00, 18.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (105, 103, 102, '2026-09-06 09:05:00', 111.00, 14.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (106, 103, 102, '2026-10-05 09:07:00', 126.00, 15.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (107, 104, 102, '2026-09-06 09:30:00', 179.00, 28.00, 'Manual', 'Dispositivo Móvil', 'Acceso despejado tras coordinación', 'Consumo superior al promedio, revisar posible fuga', 'Pendiente', 1, NOW(), NOW()),
    (108, 104, 102, '2026-10-05 09:32:00', 205.00, 26.00, 'Manual', 'Dispositivo Móvil', NULL, 'Consumo alto informado al área de redes', 'Valida', 1, NOW(), NOW()),
    (109, 105, 102, '2026-09-07 10:00:00', 438.00, 48.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura de local comercial', 'Valida', 0, NOW(), NOW()),
    (110, 105, 102, '2026-10-05 10:02:00', 482.00, 44.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura de local comercial', 'Valida', 0, NOW(), NOW()),
    (111, 106, 102, '2026-09-07 10:30:00', 136.00, 17.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (112, 106, 102, '2026-10-05 10:32:00', 151.00, 15.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (113, 107, 102, '2026-09-08 08:20:00', 124.00, 16.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (114, 107, 102, '2026-10-05 08:22:00', 139.00, 15.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (115, 108, 102, '2026-09-08 08:50:00', 194.00, 31.00, 'Manual', 'Dispositivo Móvil', NULL, 'Consumo dentro del rango histórico', 'Valida', 0, NOW(), NOW()),
    (116, 108, 102, '2026-10-05 08:52:00', 219.00, 25.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (117, 109, 102, '2026-09-08 09:20:00', 117.00, 15.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (118, 109, 102, '2026-10-05 09:22:00', 131.00, 14.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (119, 110, 102, '2026-09-09 09:50:00', 144.00, 17.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (120, 110, 102, '2026-10-05 09:52:00', 158.00, 14.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (121, 111, 102, '2026-09-09 10:20:00', 364.00, 42.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura de local comercial', 'Valida', 0, NOW(), NOW()),
    (122, 111, 102, '2026-10-05 10:22:00', 397.00, 33.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura de local comercial', 'Valida', 0, NOW(), NOW()),
    (123, 112, 102, '2026-09-10 08:10:00', 161.00, 19.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (124, 112, 102, '2026-10-05 08:12:00', 176.00, 15.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (125, 113, 102, '2026-09-10 08:40:00', 130.00, 15.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (126, 113, 102, '2026-10-05 08:42:00', 145.00, 15.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (127, 114, 102, '2026-09-10 09:10:00', 164.00, 24.00, 'Manual', 'Dispositivo Móvil', NULL, 'Consumo estable', 'Valida', 0, NOW(), NOW()),
    (128, 114, 102, '2026-10-05 09:12:00', 188.00, 24.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (129, 115, 102, '2026-09-10 09:40:00', 139.00, 18.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (130, 115, 102, '2026-10-05 09:42:00', 153.00, 14.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (131, 116, 102, '2026-09-11 10:10:00', 145.00, 20.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (132, 116, 102, '2026-10-05 10:12:00', 164.00, 19.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (133, 117, 102, '2026-09-11 10:40:00', 121.00, 17.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (134, 117, 102, '2026-10-05 10:42:00', 137.00, 16.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (135, 118, 102, '2026-09-12 08:10:00', 157.00, 22.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (136, 118, 102, '2026-10-05 08:12:00', 181.00, 24.00, 'Manual', 'Dispositivo Móvil', NULL, 'Consumo levemente superior al promedio', 'Valida', 0, NOW(), NOW()),
    (137, 119, 102, '2026-09-12 08:40:00', 135.00, 16.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (138, 119, 102, '2026-10-05 08:42:00', 149.00, 14.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura normal', 'Valida', 0, NOW(), NOW()),
    (139, 120, 102, '2026-09-12 09:10:00', 397.00, 45.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura de local comercial', 'Valida', 0, NOW(), NOW()),
    (140, 120, 102, '2026-10-05 09:12:00', 436.00, 39.00, 'Manual', 'Dispositivo Móvil', NULL, 'Lectura de local comercial', 'Valida', 0, NOW(), NOW());

INSERT IGNORE INTO facturas
    (id, cuenta_id, numero, tipo_documento, folio, periodo, fecha_emision, fecha_vencimiento, lectura_anterior, lectura_actual, consumo, subtotal, subsidio, iva, total, saldo_pendiente, estado, created_at, updated_at)
VALUES
    (101, 101, 'BOL-DEMO-202609-0101', 'Boleta Electrónica', 'D0101', '2026-09', '2026-09-10', '2026-09-30', 126.00, 142.00, 16.00, 14500.00, 0.00, 2755.00, 17255.00, 0.00, 'Pagada', NOW(), NOW()),
    (102, 102, 'BOL-DEMO-202609-0102', 'Boleta Electrónica', 'D0102', '2026-09', '2026-09-10', '2026-09-30', 150.00, 168.00, 18.00, 18000.00, 0.00, 3420.00, 21420.00, 21420.00, 'Emitida', NOW(), NOW()),
    (103, 103, 'BOL-DEMO-202609-0103', 'Boleta Electrónica', 'D0103', '2026-09', '2026-09-10', '2026-09-30', 111.00, 126.00, 15.00, 13200.00, 0.00, 2508.00, 15708.00, 0.00, 'Pagada', NOW(), NOW()),
    (104, 104, 'BOL-DEMO-202609-0104', 'Boleta Electrónica', 'D0104', '2026-09', '2026-09-10', '2026-09-30', 179.00, 205.00, 26.00, 32800.00, 0.00, 6232.00, 39032.00, 39032.00, 'Emitida', NOW(), NOW()),
    (105, 105, 'Factura-DEMO-202609-0105', 'Factura Electrónica', 'D0105', '2026-09', '2026-09-10', '2026-09-30', 438.00, 482.00, 44.00, 62000.00, 0.00, 11780.00, 73780.00, 0.00, 'Pagada', NOW(), NOW()),
    (106, 106, 'BOL-DEMO-202609-0106', 'Boleta Electrónica', 'D0106', '2026-09', '2026-09-10', '2026-09-30', 136.00, 151.00, 15.00, 16200.00, 0.00, 3078.00, 19278.00, 19278.00, 'Emitida', NOW(), NOW()),
    (107, 107, 'BOL-DEMO-202609-0107', 'Boleta Electrónica', 'D0107', '2026-09', '2026-09-10', '2026-09-30', 124.00, 139.00, 15.00, 15000.00, 0.00, 2850.00, 17850.00, 0.00, 'Pagada', NOW(), NOW()),
    (108, 108, 'BOL-DEMO-202609-0108', 'Boleta Electrónica', 'D0108', '2026-09', '2026-09-10', '2026-09-30', 194.00, 219.00, 25.00, 34924.00, 0.00, 6636.00, 41560.00, 41560.00, 'Emitida', NOW(), NOW()),
    (109, 109, 'BOL-DEMO-202609-0109', 'Boleta Electrónica', 'D0109', '2026-09', '2026-09-10', '2026-09-30', 117.00, 131.00, 14.00, 14000.00, 0.00, 2660.00, 16660.00, 0.00, 'Pagada', NOW(), NOW()),
    (110, 110, 'BOL-DEMO-202609-0110', 'Boleta Electrónica', 'D0110', '2026-09', '2026-09-10', '2026-09-30', 144.00, 158.00, 14.00, 16678.00, 0.00, 3169.00, 19847.00, 19847.00, 'Emitida', NOW(), NOW()),
    (111, 111, 'Factura-DEMO-202609-0111', 'Factura Electrónica', 'D0111', '2026-09', '2026-09-10', '2026-09-30', 364.00, 397.00, 33.00, 51000.00, 0.00, 9690.00, 60690.00, 0.00, 'Pagada', NOW(), NOW()),
    (112, 112, 'BOL-DEMO-202609-0112', 'Boleta Electrónica', 'D0112', '2026-09', '2026-09-10', '2026-09-30', 161.00, 176.00, 15.00, 22807.00, 0.00, 4333.00, 27140.00, 27140.00, 'Emitida', NOW(), NOW()),
    (113, 113, 'BOL-DEMO-202609-0113', 'Boleta Electrónica', 'D0113', '2026-09', '2026-09-10', '2026-09-30', 130.00, 145.00, 15.00, 14900.00, 0.00, 2831.00, 17731.00, 0.00, 'Pagada', NOW(), NOW()),
    (114, 114, 'BOL-DEMO-202609-0114', 'Boleta Electrónica', 'D0114', '2026-09', '2026-09-10', '2026-09-30', 164.00, 188.00, 24.00, 29260.00, 0.00, 5560.00, 34820.00, 34820.00, 'Emitida', NOW(), NOW()),
    (115, 115, 'BOL-DEMO-202609-0115', 'Boleta Electrónica', 'D0115', '2026-09', '2026-09-10', '2026-09-30', 139.00, 153.00, 14.00, 15800.00, 0.00, 3002.00, 18802.00, 0.00, 'Pagada', NOW(), NOW()),
    (116, 116, 'BOL-DEMO-202609-0116', 'Boleta Electrónica', 'D0116', '2026-09', '2026-09-10', '2026-09-30', 145.00, 164.00, 19.00, 20100.00, 0.00, 3819.00, 23919.00, 23919.00, 'Emitida', NOW(), NOW()),
    (117, 117, 'BOL-DEMO-0117', 'Boleta Electrónica', 'D0117', '2026-09', '2026-09-10', '2026-09-30', 121.00, 137.00, 16.00, 15100.00, 0.00, 2869.00, 17969.00, 0.00, 'Pagada', NOW(), NOW()),
    (118, 118, 'BOL-DEMO-202609-0118', 'Boleta Electrónica', 'D0118', '2026-09', '2026-09-10', '2026-09-30', 157.00, 181.00, 24.00, 25840.00, 0.00, 4910.00, 30750.00, 30750.00, 'Emitida', NOW(), NOW()),
    (119, 119, 'BOL-DEMO-202609-0119', 'Boleta Electrónica', 'D0119', '2026-09', '2026-09-10', '2026-09-30', 135.00, 149.00, 14.00, 15300.00, 0.00, 2907.00, 18207.00, 0.00, 'Pagada', NOW(), NOW()),
    (120, 120, 'Factura-DEMO-202609-0120', 'Factura Electrónica', 'D0120', '2026-09', '2026-09-10', '2026-09-30', 397.00, 436.00, 39.00, 38000.00, 0.00, 7220.00, 45220.00, 45220.00, 'Emitida', NOW(), NOW());

INSERT IGNORE INTO pagos
    (id, cuenta_id, factura_id, monto, fecha_pago, medio_pago, numero_transaccion, estado, referencia, fecha_conciliacion, created_at, updated_at)
VALUES
    (101, 101, 101, 17255.00, '2026-09-25 12:14:00', 'Webpay', 'TRX-DEMO-0101', 'Conciliado', 'Pago en sucursal virtual', '2026-09-25 15:00:00', NOW(), NOW()),
    (102, 103, 103, 15708.00, '2026-09-26 09:42:00', 'Transferencia', 'TRX-DEMO-0102', 'Conciliado', 'Transferencia bancaria', '2026-09-26 13:00:00', NOW(), NOW()),
    (103, 105, 105, 73780.00, '2026-09-24 16:05:00', 'Webpay', 'TRX-DEMO-0103', 'Conciliado', 'Pago factura comercial', '2026-09-24 18:00:00', NOW(), NOW()),
    (104, 107, 107, 17850.00, '2026-09-27 11:30:00', 'Servipag', 'TRX-DEMO-0104', 'Procesado', 'Recaudación externa', NULL, NOW(), NOW()),
    (105, 109, 109, 16660.00, '2026-09-28 10:18:00', 'Webpay', 'TRX-DEMO-0105', 'Conciliado', 'Pago en sucursal virtual', '2026-09-28 12:00:00', NOW(), NOW()),
    (106, 111, 111, 60690.00, '2026-09-29 14:20:00', 'Transferencia', 'TRX-DEMO-0106', 'Conciliado', 'Transferencia bancaria', '2026-09-29 17:00:00', NOW(), NOW()),
    (107, 113, 113, 17731.00, '2026-09-30 09:10:00', 'Caja', 'TRX-DEMO-0107', 'Conciliado', 'Pago presencial', '2026-09-30 09:30:00', NOW(), NOW()),
    (108, 115, 115, 18802.00, '2026-09-30 16:45:00', 'Webpay', 'TRX-DEMO-0108', 'Conciliado', 'Pago en sucursal virtual', '2026-09-30 18:00:00', NOW(), NOW()),
    (109, 117, 117, 17969.00, '2026-10-01 13:05:00', 'Transferencia', 'TRX-DEMO-0109', 'Procesado', 'Transferencia bancaria', NULL, NOW(), NOW()),
    (110, 119, 119, 18207.00, '2026-10-02 10:50:00', 'Webpay', 'TRX-DEMO-0110', 'Conciliado', 'Pago en sucursal virtual', '2026-10-02 13:00:00', NOW(), NOW());

INSERT IGNORE INTO tickets
    (id, cliente_id, cuenta_id, usuario_id, numero_ticket, tipo, categoria, canal, titulo, descripcion, prioridad, estado, departamento_asignado, fecha_creacion, fecha_asignacion, fecha_resolucion, respuesta, satisfaccion, created_at, updated_at)
VALUES
    (101, 101, 101, 101, 'TCK-DEMO-0101', 'Consulta', 'Facturación', 'Sucursal Virtual', 'Consulta por fecha de vencimiento', 'Cliente solicita confirmar la fecha de vencimiento de su boleta de septiembre.', 'Baja', 'Resuelto', 'Atención al Cliente', '2026-09-15 10:05:00', '2026-09-15 10:20:00', '2026-09-15 11:10:00', 'Se informó vencimiento y medios de pago disponibles.', 5, NOW(), NOW()),
    (102, 104, 104, 104, 'TCK-DEMO-0102', 'Reclamo', 'Fuga en Red', 'Teléfono', 'Baja presión de agua', 'Cliente informa baja presión durante la mañana y solicita revisión de la conexión.', 'Alta', 'En Proceso', 'Operaciones y Redes', '2026-09-20 08:35:00', '2026-09-20 09:00:00', NULL, NULL, NULL, NOW(), NOW()),
    (103, 105, 105, 101, 'TCK-DEMO-0103', 'Solicitud', 'Cambio de titularidad', 'Presencial', 'Actualización de datos comerciales', 'Solicitud de actualización del contacto administrativo del local comercial.', 'Media', 'Cerrado', 'Atención al Cliente', '2026-09-22 15:10:00', '2026-09-22 15:25:00', '2026-09-23 12:00:00', 'Datos actualizados y validados.', 4, NOW(), NOW()),
    (104, 108, 108, 104, 'TCK-DEMO-0104', 'Incidencia', 'Medidor', 'Chat en Línea', 'Revisión de lectura atípica', 'La lectura registrada presenta un aumento de consumo respecto del promedio de la cuenta.', 'Alta', 'En Proceso', 'Operaciones y Redes', '2026-09-25 09:45:00', '2026-09-25 10:05:00', NULL, NULL, NULL, NOW(), NOW()),
    (105, 110, 110, 101, 'TCK-DEMO-0105', 'Consulta', 'Pagos', 'Correo Electrónico', 'Confirmación de pago Webpay', 'Cliente solicita confirmación de un pago realizado por la sucursal virtual.', 'Media', 'Resuelto', 'Facturación y Recaudación', '2026-09-28 13:20:00', '2026-09-28 13:40:00', '2026-09-28 14:15:00', 'Pago identificado y asociado a la cuenta.', 5, NOW(), NOW()),
    (106, 112, 112, 103, 'TCK-DEMO-0106', 'Reclamo', 'Facturación', 'Sucursal Virtual', 'Diferencia en monto facturado', 'Cliente solicita revisar el monto de la boleta por consumo superior al esperado.', 'Media', 'Pendiente', 'Facturación y Recaudación', '2026-09-29 16:05:00', NULL, NULL, NULL, NULL, NOW(), NOW()),
    (107, 114, 114, 104, 'TCK-DEMO-0107', 'Solicitud', 'Reposición de servicio', 'Teléfono', 'Consulta por convenio de pago', 'Cliente solicita alternativas para regularizar saldo vencido y evitar corte.', 'Alta', 'En Proceso', 'Operaciones y Redes', '2026-10-01 11:30:00', '2026-10-01 12:00:00', NULL, NULL, NULL, NOW(), NOW()),
    (108, 117, 117, 103, 'TCK-DEMO-0108', 'Consulta', 'Medios de Pago', 'Sucursal Virtual', 'Medios de pago disponibles', 'Cliente consulta si puede pagar mediante transferencia bancaria.', 'Baja', 'Cerrado', 'Facturación y Recaudación', '2026-10-02 09:15:00', '2026-10-02 09:25:00', '2026-10-02 10:00:00', 'Se enviaron los datos de transferencia vigentes.', 5, NOW(), NOW()),
    (109, 119, 119, 101, 'TCK-DEMO-0109', 'Solicitud', 'Lectura de medidor', 'Correo Electrónico', 'Solicitud de revisión de lectura', 'Cliente solicita revisar la lectura mensual registrada en su domicilio.', 'Media', 'Pendiente', 'Lecturas y Terreno', '2026-10-03 14:40:00', NULL, NULL, NULL, NULL, NOW(), NOW()),
    (110, 120, 120, 104, 'TCK-DEMO-0110', 'Reclamo', 'Fuga en Red', 'Teléfono', 'Fuga visible en calzada', 'Comercio informa acumulación de agua en la calzada frente al local.', 'Urgente', 'En Proceso', 'Operaciones y Redes', '2026-10-04 07:25:00', '2026-10-04 07:40:00', NULL, NULL, NULL, NOW(), NOW());

INSERT IGNORE INTO notificaciones
    (id, cliente_id, tipo, canal, titulo, mensaje, estado, fecha_envio, fecha_lectura, created_at, updated_at)
VALUES
    (101, 101, 'Informativo', 'Correo Electrónico', 'Boleta de septiembre disponible', 'Tu boleta del periodo 2026-09 ya está disponible para consulta.', 'Leído', '2026-09-10 12:00:00', '2026-09-11 08:30:00', NOW(), NOW()),
    (102, 102, 'Cobranza', 'Correo Electrónico', 'Boleta pendiente de pago', 'Recuerda pagar tu boleta antes del 30 de septiembre para mantener tu cuenta al día.', 'Enviado', '2026-09-10 12:00:00', NULL, NOW(), NOW()),
    (103, 103, 'Informativo', 'Sucursal Virtual', 'Pago recibido', 'Registramos correctamente el pago de tu boleta de septiembre.', 'Leído', '2026-09-26 14:00:00', '2026-09-26 15:10:00', NOW(), NOW()),
    (104, 104, 'Cobranza', 'SMS', 'Saldo vencido pendiente', 'Tu cuenta registra un saldo vencido. Ingresa a la sucursal virtual para revisar opciones de pago.', 'Enviado', '2026-10-01 09:00:00', NULL, NOW(), NOW()),
    (105, 105, 'Informativo', 'Correo Electrónico', 'Pago conciliado', 'Tu pago fue conciliado exitosamente y el saldo de tu cuenta está actualizado.', 'Leído', '2026-09-25 09:00:00', '2026-09-25 09:30:00', NOW(), NOW()),
    (106, 106, 'Cobranza', 'Sucursal Virtual', 'Boleta pendiente de pago', 'Tu boleta del periodo 2026-09 se encuentra pendiente de pago.', 'Enviado', '2026-09-10 12:00:00', NULL, NOW(), NOW()),
    (107, 107, 'Informativo', 'Correo Electrónico', 'Pago recibido', 'Registramos correctamente el pago de tu boleta de septiembre.', 'Leído', '2026-09-27 13:00:00', '2026-09-27 13:05:00', NOW(), NOW()),
    (108, 108, 'Cobranza', 'SMS', 'Saldo vencido pendiente', 'Tu cuenta registra un saldo vencido. Revisa tu saldo y medios de pago disponibles.', 'Enviado', '2026-10-01 09:00:00', NULL, NOW(), NOW()),
    (109, 109, 'Informativo', 'Correo Electrónico', 'Pago conciliado', 'Tu pago fue conciliado exitosamente.', 'Leído', '2026-09-29 12:00:00', '2026-09-29 12:20:00', NOW(), NOW()),
    (110, 110, 'Cobranza', 'Sucursal Virtual', 'Boleta pendiente de pago', 'Tu boleta del periodo 2026-09 se encuentra pendiente de pago.', 'Enviado', '2026-09-10 12:00:00', NULL, NOW(), NOW()),
    (111, 111, 'Informativo', 'Correo Electrónico', 'Pago recibido', 'Registramos correctamente el pago de tu boleta de septiembre.', 'Leído', '2026-09-30 18:30:00', '2026-09-30 19:00:00', NOW(), NOW()),
    (112, 112, 'Cobranza', 'Correo Electrónico', 'Boleta pendiente de pago', 'Tu boleta del periodo 2026-09 se encuentra pendiente de pago.', 'Enviado', '2026-09-10 12:00:00', NULL, NOW(), NOW()),
    (113, 113, 'Informativo', 'Sucursal Virtual', 'Pago recibido', 'Registramos correctamente el pago de tu boleta de septiembre.', 'Leído', '2026-09-30 10:00:00', '2026-09-30 10:12:00', NOW(), NOW()),
    (114, 114, 'Cobranza', 'SMS', 'Saldo vencido pendiente', 'Tu cuenta registra un saldo vencido. Revisa las alternativas de regularización.', 'Enviado', '2026-10-01 09:00:00', NULL, NOW(), NOW()),
    (115, 115, 'Informativo', 'Correo Electrónico', 'Pago recibido', 'Registramos correctamente el pago de tu boleta de septiembre.', 'Leído', '2026-09-30 19:00:00', '2026-10-01 08:00:00', NOW(), NOW()),
    (116, 116, 'Cobranza', 'Sucursal Virtual', 'Boleta pendiente de pago', 'Tu boleta del periodo 2026-09 se encuentra pendiente de pago.', 'Enviado', '2026-09-10 12:00:00', NULL, NOW(), NOW()),
    (117, 117, 'Informativo', 'Correo Electrónico', 'Pago recibido', 'Registramos correctamente el pago de tu boleta de septiembre.', 'Leído', '2026-10-01 14:00:00', '2026-10-01 14:20:00', NOW(), NOW()),
    (118, 118, 'Cobranza', 'Correo Electrónico', 'Boleta pendiente de pago', 'Tu boleta del periodo 2026-09 se encuentra pendiente de pago.', 'Enviado', '2026-09-10 12:00:00', NULL, NOW(), NOW()),
    (119, 119, 'Informativo', 'Sucursal Virtual', 'Pago recibido', 'Registramos correctamente el pago de tu boleta de septiembre.', 'Leído', '2026-10-02 14:00:00', '2026-10-02 14:15:00', NOW(), NOW()),
    (120, 120, 'Cobranza', 'SMS', 'Saldo vencido pendiente', 'Tu cuenta registra un saldo vencido. Revisa las alternativas de regularización.', 'Enviado', '2026-10-01 09:00:00', NULL, NOW(), NOW());

-- Ajustar punteros AUTO_INCREMENT para no colisionar con futuras inserciones desde la app web
ALTER TABLE users AUTO_INCREMENT = 200;
ALTER TABLE clientes AUTO_INCREMENT = 200;
ALTER TABLE cuentas AUTO_INCREMENT = 200;
ALTER TABLE medidores AUTO_INCREMENT = 200;
ALTER TABLE lecturas AUTO_INCREMENT = 200;
ALTER TABLE facturas AUTO_INCREMENT = 200;
ALTER TABLE pagos AUTO_INCREMENT = 200;
ALTER TABLE tickets AUTO_INCREMENT = 200;
ALTER TABLE notificaciones AUTO_INCREMENT = 200;

SET FOREIGN_KEY_CHECKS = 1;
SET UNIQUE_CHECKS = 1;