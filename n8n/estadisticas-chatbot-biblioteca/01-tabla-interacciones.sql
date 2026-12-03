-- ═══════════════════════════════════════════════════════════════
-- Registro de uso del Chatbot de la Biblioteca Virtual UAPA
-- Ejecutar UNA vez en la misma base que usa la credencial
-- "Postgres account" (donde está warehouse.biblioteca_contexto).
-- ═══════════════════════════════════════════════════════════════
CREATE SCHEMA IF NOT EXISTS warehouse;

CREATE TABLE IF NOT EXISTS warehouse.chatbot_interacciones (
  id                  bigserial PRIMARY KEY,
  creado_en           timestamptz NOT NULL DEFAULT now(),
  session_id          text,
  mensaje             text,
  keywords            text[]  NOT NULL DEFAULT '{}',
  area_academica      text,
  tipo_consulta       text,      -- simple | busqueda | fallback
  paginas_encontradas integer NOT NULL DEFAULT 0,
  paginas_urls        text[]  NOT NULL DEFAULT '{}',
  respuesta           text,
  respuesta_ok        boolean NOT NULL DEFAULT true,  -- false = la IA no respondió y se usó el mensaje de error
  tiempo_ms           integer
);

CREATE INDEX IF NOT EXISTS chatbot_interacciones_creado_idx  ON warehouse.chatbot_interacciones (creado_en);
CREATE INDEX IF NOT EXISTS chatbot_interacciones_session_idx ON warehouse.chatbot_interacciones (session_id);

-- (Opcional) Borrar registros de más de un año:
-- DELETE FROM warehouse.chatbot_interacciones WHERE creado_en < now() - interval '1 year';
