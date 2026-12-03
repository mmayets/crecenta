# Informe de estadísticas · Chatbot de la Biblioteca Virtual UAPA

Para el flujo **Chatbot Producción** (webhook `POST /webhook/chatbot-biblioteca`).

| Archivo | Qué es |
|---|---|
| `01-tabla-interacciones.sql` | Crea `warehouse.chatbot_interacciones`, donde se registra cada mensaje del chatbot. |
| `02-chatbot-produccion-con-registro.json` | Tu flujo **Chatbot Producción** igual que antes, más 3 nodos al final que guardan el registro. |
| `03-workflow-estadisticas-chatbot.json` | Flujo nuevo: webhook **GET** que devuelve el informe en JSON. |
| `informe-chatbot-biblioteca.html` | Página que se abre localmente (doble clic), llama al webhook y dibuja el informe. |

## Por qué hace falta un registro

El chatbot actual no guarda las conversaciones: *Simple Memory* vive en la memoria de n8n y se pierde.
Sin registro solo se puede informar del **contenido** de la biblioteca (`warehouse.biblioteca_contexto`).
Con el registro también se ve el **uso**: mensajes por día y hora, preguntas frecuentes, búsquedas sin resultados,
páginas que más se usan en las respuestas, áreas académicas y tiempo de respuesta.

## Instalación

1. Ejecuta `01-tabla-interacciones.sql` en la base de la credencial **Postgres account**.
2. Chatbot con registro: importa `02-chatbot-produccion-con-registro.json` (*Workflows → Import from file*),
   desactiva el flujo anterior y activa este (usa la misma ruta `chatbot-biblioteca`).
   Cambios respecto a tu flujo:
   - **Extraer Keywords**: además devuelve `recibido_en` (para medir el tiempo de respuesta).
   - **Limpiar Respuesta → Preparar Registro → Registrar Interacción → Devolver Respuesta**.
     El chat responde exactamente lo mismo (`{ output }`). Si el INSERT falla, el chat responde igual.
3. Estadísticas: importa `03-workflow-estadisticas-chatbot.json`, revisa que los nodos Postgres usen
   **Postgres account** y actívalo. URL: `https://<tu-n8n>/webhook/estadisticas-chatbot-biblioteca`.
4. (Recomendado) Define `REPORT_TOKEN` en el nodo **Parámetros** y escríbelo en el campo *Token* del HTML:
   el informe de uso muestra preguntas reales de los usuarios.

## Uso del HTML

Abre `informe-chatbot-biblioteca.html`, pega la URL del webhook (queda guardada en el navegador),
elige el informe (por defecto **Biblioteca**) y el periodo, y pulsa **Generar informe**.
Puedes imprimirlo o guardarlo como PDF, o descargarlo en CSV o JSON. **Ver ejemplo** muestra datos ficticios sin llamar a n8n.

El HTML hace un `GET` sin cabeceras propias, así que el navegador no envía la petición previa de CORS. El webhook tiene
*Allowed Origins* = `*` y responde con `Access-Control-Allow-Origin: *`, por eso funciona desde `file://`.

## Parámetros del webhook

`GET /webhook/estadisticas-chatbot-biblioteca?fuente=biblioteca&desde=2026-11-01&hasta=2026-11-30&top=10&token=...`

- `fuente`: `biblioteca` (por defecto) o `interacciones` (también acepta `uso`)
- `desde` / `hasta`: `AAAA-MM-DD` (por defecto, los últimos 30 días; zona horaria de Santo Domingo)
- `top`: tamaño de los rankings, de 1 a 50 (por defecto 10)

## Qué incluye cada informe

**Biblioteca** (`warehouse.biblioteca_contexto`): total de páginas, páginas con palabras clave, palabras de contenido,
antigüedad de las páginas, actualizaciones por mes, palabras clave más frecuentes, cobertura por área académica
(con las mismas raíces que usa *Extraer Keywords*), páginas recientes, desactualizadas y con poco contenido.
Si existe el registro, también incluye las páginas más usadas en respuestas, las páginas que nunca se usaron y los temas buscados sin contenido.

**Uso del asistente** (`warehouse.chatbot_interacciones`): mensajes, conversaciones, días con actividad, búsquedas con y sin resultados,
respuestas fallidas de la IA, tiempo medio y p90, mensajes por día, hora y día de la semana, tipo de consulta, área académica,
palabras más buscadas, preguntas frecuentes, preguntas sin resultados y mensajes por conversación.

El flujo revisa `information_schema` antes de armar la consulta. Si falta la tabla de registro, el informe de la Biblioteca
sale igual (con un aviso) y el de uso explica qué hay que instalar.
