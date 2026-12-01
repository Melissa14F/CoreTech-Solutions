-- V21 · Quién puso cada día no hábil: Colombia (festivo oficial) o la empresa (un día en que no se atiende).
--
-- Los festivos de Colombia se calculan solos (ley Emiliani y Semana Santa) y se completan en esta tabla para los próximos años,
-- así que nadie los administra. Lo único que gestiona la administración desde el panel son los días en que la empresa
-- no atiende por una decisión propia (un cierre, una jornada interna…). Las filas que ya existen son festivos oficiales.

ALTER TABLE dias_no_habiles
  ADD COLUMN origen varchar(10) NOT NULL DEFAULT 'FESTIVO',
  ADD CONSTRAINT ck_dias_no_habiles_origen CHECK (origen IN ('FESTIVO', 'EMPRESA'));

COMMENT ON COLUMN dias_no_habiles.origen IS 'FESTIVO = festivo oficial de Colombia (se completa solo; no se cambia desde el panel); EMPRESA = día sin atención por decisión de la empresa (lo gestiona la administración)';
