# Informe de estadísticas del Asistente Virtual

Dos piezas:

| Archivo | Qué es |
|---|---|
| `workflow-estadisticas-asistente.json` | Flujo de n8n con un webhook **GET** que devuelve el informe en JSON. |
| `informe-estadisticas.html` | Página que se abre localmente (doble clic), llama al webhook y dibuja el informe. |

## Instalación en n8n

1. En n8n: *Workflows → Import from file* → `workflow-estadisticas-asistente.json`.
2. Revisa que los dos nodos Postgres (`Detectar Esquema`, `Ejecutar Informe`) usen la credencial
   **Postgres account** (la misma del flujo *Data Warehouse Producción*).
3. Activa el flujo. La URL queda así: `https://<tu-n8n>/webhook/estadisticas-asistente`.
4. (Opcional) Define un token en `REPORT_TOKEN`, dentro del nodo **Code: Parámetros**, y escríbelo
   en el campo *Token* del HTML.

## Uso del HTML

Abre `informe-estadisticas.html` en el navegador, pega la URL del webhook (se guarda en el navegador),
elige la fuente (por defecto **Biblioteca Virtual**) y el periodo, y pulsa **Generar informe**.
Luego puedes imprimirlo o guardarlo como PDF, o descargarlo en CSV o JSON. El botón **Ver ejemplo** muestra datos ficticios sin llamar a n8n.

El HTML usa `GET` sin cabeceras propias, así que el navegador no envía la petición previa de CORS. El webhook
responde con `Access-Control-Allow-Origin: *` y tiene *Allowed Origins* = `*`, de modo que funciona desde `file://`.

## Parámetros del webhook

`GET /webhook/estadisticas-asistente?fuente=biblioteca&desde=2026-11-01&hasta=2026-11-30&top=10&token=...`

- `fuente`: `biblioteca` (por defecto), `gth`, `poa`, `cep`, `todas`
- `desde` / `hasta`: `AAAA-MM-DD` (por defecto, los últimos 30 días)
- `top`: tamaño de los rankings, de 1 a 50 (por defecto 10)

## De dónde salen los datos

- `public.session_query`: guarda cada SQL que ejecutó el asistente. La fuente se identifica por el prefijo
  de la tabla (`biblioteca_`, `gth_`/`colaboradores_completo`, `poa_`, `cep_`). De aquí salen el total de
  consultas, las tendencias por día, hora y día de la semana, los **términos buscados** (los `ILIKE '%...%'`) y las tablas usadas.
- `warehouse.query_cache`: guarda las preguntas literales y su `hit_count`, filtradas por `contexto_id`
  (3 = Biblioteca, 2 = GTH, 4–11 = POA, 12 = CEP). De aquí salen las preguntas frecuentes y el uso por contexto.
- `warehouse.biblioteca_contexto` (solo para la fuente Biblioteca): total de páginas, páginas que coinciden
  con los términos buscados, páginas que nadie consultó y contenido actualizado recientemente.

El flujo revisa `information_schema` antes de armar la consulta, así que nunca usa columnas que no existen.
Si una tabla no tiene columna de fecha, el informe sale igual y avisa (en *Avisos del flujo*) que no pudo
filtrar por periodo. Para tener tendencias por día y hora, la tabla de consultas necesita una columna de fecha:

```sql
ALTER TABLE public.session_query ADD COLUMN created_at timestamptz DEFAULT now();
ALTER TABLE warehouse.query_cache ADD COLUMN created_at timestamptz DEFAULT now();
```

> Nota: las respuestas que generó Gemini sin consultar datos (ruta *GENERAL*) no quedan en `session_query`.
> Solo aparecen en las preguntas frecuentes si pasaron por la caché.
