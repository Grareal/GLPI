-- ============================================================
-- Índices MySQL para GLPI
-- Ejecutar: mysql -u root -p glpi < scripts/glpi_indexes.sql
-- ============================================================

-- Activos principales
ALTER TABLE glpi_computers       ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_computers       ADD INDEX IF NOT EXISTS idx_serial (serial);
ALTER TABLE glpi_computers       ADD INDEX IF NOT EXISTS idx_otherserial (otherserial);
ALTER TABLE glpi_monitors        ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_networkequipments ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_peripherals     ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_phones          ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_printers        ADD INDEX IF NOT EXISTS idx_name (name);

-- Tickets y relaciones
ALTER TABLE glpi_tickets         ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_tickets         ADD INDEX IF NOT EXISTS idx_date_creation (date_creation);
ALTER TABLE glpi_items_tickets   ADD INDEX IF NOT EXISTS idx_tickets_id (tickets_id);
ALTER TABLE glpi_items_tickets   ADD INDEX IF NOT EXISTS idx_items_id (items_id);

-- Tablas de lookup (más consultadas)
ALTER TABLE glpi_locations       ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_manufacturers   ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_states          ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_computermodels  ADD INDEX IF NOT EXISTS idx_name (name);
ALTER TABLE glpi_users           ADD INDEX IF NOT EXISTS idx_name (name);

-- Logs
ALTER TABLE glpi_logs            ADD INDEX IF NOT EXISTS idx_items_id (items_id);
ALTER TABLE glpi_logs            ADD INDEX IF NOT EXISTS idx_date_mod (date_mod);