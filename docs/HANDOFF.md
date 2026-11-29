# STREEX — HANDOFF maestro

Checkpoint: 2026-11-29. S01–S04 están HECHAS; S04 cerró con lockfile Bun v3 y excepción documentada para `esbuild@0.27.7`. S02.3 está validada en Production para aceptación, rechazo, reintento idempotente y Calendar. P01 sigue afectada por Places Autocomplete 403 `PERMISSION_DENIED`; causa en Google Cloud sin aislar. S05 aplicó contención de tablas y lifecycle de Storage; CI aislado y políticas Production verificados. Falta QA autenticada de Data API, Storage y handlers con identidad segura, por lo que G0 sigue abierto. Passenger Music status copy se publicó; tablet QA aún pendiente. La entrada pública `getstreex.com` apunta a Rides. Integración prevista: `main`. Baseline de auditoría: c38d98f.

## Reanudar aquí

**Siguiente paso: finalizar PR #3 y luego cerrar QA autenticada restante de S05.3-R.** Modelo recomendado: **Terra, razonamiento Alto**. El aislamiento de Storage ya está aplicado en Rides Production como `20261129234107_restrict_storage_lifecycle_access`; el PR sincroniza el historial local y sus checks. Después de merge, probar denegación/autorización directa con identidad/fixture segura y endpoints server-owned. No alterar bookings, memberships, uploads ni tokens reales; sin identidad sintética autorizada, documentar ese límite y mantener G0 abierto.

El audit original compartido por el propietario identificó 13 familias vulnerables. S04.2 actualizó los paquetes afectados y dejó un único advisory bajo de `esbuild`, documentado como excepción por el rango vigente de Vite 7. El lockfile y los checks están validados con Bun 1.4.3; no se requiere repetir la auditoría inicial.

S04 está cerrada con excepción documentada. `brace-expansion` se fijó por rango en `1.1.21` y `5.0.12`; `bun audit` confirma que solo queda `esbuild@0.27.7`, alerta baja del servidor de desarrollo Windows. No forzar `esbuild@0.28.1` fuera del rango de Vite 7 (`^0.27.0`); reevaluar cuando se actualice Vite/TanStack de forma compatible.

La comparación remota y la aplicación de la migración de contención ya están hechas. Las verificaciones restantes deben ser de solo lectura o usar identidades/datos sintéticos aislados; no cambiar datos operativos reales. Passenger y Horizon permanecen fuera del alcance de S05.

Evidencia S03 (2026-10-20): commit `e9ca698` publicado en `main`. Se formatearon exclusivamente `WeatherAtmosphere.tsx`, `usePassengerState.ts`, `weather.server.ts` y `weather.ts`; se configuró el preload ya existente `tests/no-network.preload.mjs` en el workflow de calidad. Prettier y `git diff --check` pasan; la suite completa pasa con 86 tests/2203 assertions. GitHub Actions run `39481034552` terminó success en Typecheck, Lint, Test y Build. Los comandos locales de typecheck/build quedaron sin salida en esta máquina, pero el run remoto concluyó todas las etapas en verde. No se alteró comportamiento de Passenger.

Evidencia S04.1/P01 (2026-10-20): `bun pm why` confirma `seroval@1.6.9` y `@tanstack/start-server-core@1.169.39`; los advisories enlazados en la auditoría fijan versiones mínimas corregidas inferiores a las resueltas actuales. `bun audit --json` falló con `ConnectionRefused`; no se cambió `package.json` ni `bun.lock`. P01 añadió clasificación segura de HTTP/API status, `ZERO_RESULTS`, errores de red y timeout en `pricing-maps.server.ts`, más cuatro pruebas simuladas; `GOOGLE_MAPS_SERVER_KEY` quedó documentada en `.env.example`. La suite completa local con preload pasa 90/90. No se hizo una llamada Google real. El conector Vercel devolvió 403 por falta de acceso a `juangaudinos-projects`; no hay CLI `vercel` instalada, por lo que el entorno Production, logs y status de la clave siguen sin verificar. La comprobación local actual no encuentra `GOOGLE_MAPS_SERVER_KEY`; una variable browser (presente o ausente) no demuestra configuración Production ni reemplaza la clave server-side.

Evidencia S04.2 (2026-10-20): el audit original identificó 13 familias vulnerables. `package.json`/`bun.lock` actualizan Vite 7.3.2→7.3.5 y Sharp 0.34.5→0.35.5, fijan versiones corregidas para Babel core, baseline-browser-mapping, Browserslist, js-yaml, nanoid, PostCSS y source-map-js; la re-resolución excluye el peer opcional Miniflare incompatible descrito arriba. Se actualizó `packageManager` a Bun 1.4.3 y el lockfile a v3 para permitir overrides por rango: `brace-expansion@1.1.21` satisface la rama minimatch 3 y `brace-expansion@5.0.12` la rama minimatch 10. `bun audit` con Bun 1.4.3 confirma una sola alerta residual, `esbuild@0.27.7`, de severidad baja, limitada al dev server en Windows; Vite 7.3.5 requiere `^0.27.0`, por lo que no se fuerza la versión 0.28.1. `bun install --frozen-lockfile` pasa; `bun pm why brace-expansion` confirma ambas versiones corregidas; typecheck pasa; tests pasan (90/90, 2222 assertions); lint termina sin errores y deja 6 advertencias de Fast Refresh; build Vite/Nitro para Vercel pasa; `git diff --check` pasa. El Bun global del propietario se actualizó a 1.4.3 para que el lockfile nuevo sea instalable localmente. No hubo cambios funcionales ni modificaciones a Passenger/Horizon. Modelo de la fase: **Terra, razonamiento Alto**; Astra no fue necesario.

Evidencia S05.1/S05.2 (2026-10-20; mitigación local comprobada, remoto no verificable): la migración `20260715035104_multi_tenant_super_admin.sql` habilita RLS y políticas tenant-scoped, pero concede permisos DML a `authenticated` en `bookings`, `reviews`, `app_settings`, `tenant_availability` y `blocked_slots`, junto con políticas de miembros `FOR ALL`; `status <> 'suspended'` también incluye membresías `invited`. Una búsqueda de todos los accesos `.from()` encontró estas cinco tablas únicamente en módulos/funciones server-side que usan `supabaseAdmin`; no se encontró uso directo del cliente browser. Un token autenticado podría, no obstante, acceder a Data API si los grants están efectivos y mutar datos fuera de la lógica de negocio. No se probó acceso cross-tenant ni se consultó una fila real. El conector lista solo `streex-aura-persona`, no Rides (`qoxczvfthlhwymygdsvi`); `supabase projects list` falló con `Transport error` y un `SELECT current_database(), current_user` directo a Rides fue rechazado con `You do not have permission to perform this action`. La migración `20261020203512_restrict_sensitive_table_api_access.sql` concede DML explícito a `service_role`, revoca privilegios de tabla a `anon`/`authenticated` y elimina las policies conocidas. El primer intento de CI mediante replay completo confirmó deuda histórica: `20260619035636_prevent_schedule_overlaps.sql` falla porque `bookings.start_at` y otras estructuras aún no existen en esa secuencia; se dejó intacta la migración histórica. El workflow se acotó a PostgreSQL descartable con fixture y probó solo la migración/contrato objetivo. CI `Database Security` terminó verde en run `39493954421`: se aplicó la migración y pasaron los tres assertions de ausencia de grants cliente, ausencia de policies directas y conservación de los 20 grants `service_role`. No es una verificación del esquema ni del acceso Data API real de Production. No se modificó la base remota ni se aplicó la migración allí. Próximo: verificar lectura efectiva remota y solo entonces decidir una aplicación controlada; no continuar a cambios que dependan del gate G0 hasta despejar o aceptar explícitamente el riesgo.

Reintento de verificación de acceso (2026-10-20, read-only): Supabase MCP `list_tables` contra el ref exacto `qoxczvfthlhwymygdsvi`, esquema `public`, devolvió `You do not have permission to perform this action`. Se confirma que no hay vía de lectura remota disponible desde esta sesión. No se aplicó SQL ni se alteraron credenciales. Por instrucción del propietario, agotar las tareas independientes locales antes de volver a pedir intervención; no saltar G0 en funciones que dependan de permisos de producción.

Avance P01 (2026-10-20, verificación directa posterior): la comprobación local no encuentra un valor no vacío para `GOOGLE_MAPS_SERVER_KEY` en `.env`. Se añadió una prueba que asegura que su ausencia produce un error explícito sin solicitud de red; `bun test tests/pricing-maps.test.mjs` pasa 5/5 y `git diff --check` pasa. La sesión autenticada de Vercel permite confirmar metadatos (sin revelar valores): `GOOGLE_MAPS_SERVER_KEY` está asignada a Production, Preview y Development; `VITE_GOOGLE_MAPS_BROWSER_KEY` está asignada a Production y Preview. El formulario real de Production, probado una sola vez con la dirección pública “Salt Lake City International Airport” y sin enviar reserva, falla en autocomplete. Safari Web Inspector registró `403` del endpoint `places.googleapis.com/$rpc/google.maps.places.v1.Places/AutocompletePlaces` y `RpcError(PERMISSION_DENIED): The caller does not have permission`. Por tanto, ya no es correcto describir el único problema como “configuración de Production no verificada”: la variable existe, pero su valor efectivo/permisos de Google Cloud no se pudieron inspeccionar. La respuesta de servidor y la validez de `GOOGLE_MAPS_SERVER_KEY` siguen sin probarse. No se reveló ni cambió ningún secreto/configuración, no hubo llamadas repetidas ni se creó una reserva. Causa probable aún por aislar en Google Cloud (API habilitada, restricciones de API/referrer/proyecto o autorización); no aplicar cambios hasta verificar el proyecto exacto y el diagnóstico del proveedor.

S02.1 decidida: 72 horas y enlaces UUID heredados neutrales, con reemisión manual. S02.2 implementada: `/booking/accept` y `/booking/decline` sólo consultan estado al abrirse; una acción POST deliberada exige capacidad HMAC vinculada a reserva, acción y caducidad. La transición `quoted` usa compare-and-set para que aceptación/rechazo concurrentes tengan un único ganador; las pantallas heredadas no consultan ni mutan una reserva. Los envíos Admin/Pricing verifican la configuración antes de actualizar la cotización. La clave dedicada fue configurada por el propietario y no fue leída ni verificada directamente durante esta fase; el código conserva el secreto de preview existente como fallback acotado, nunca el secreto de Calendar.

Evidencia S02.3 (2026-10-20; QA de Production reportado por el propietario): la reserva QA de aceptación permaneció `Confirmed`; el correo de la cotización llegó al buzón controlado, abrir Accept Ride no mutó el estado, la confirmación deliberada produjo una sola transición y el reintento mostró la respuesta ya procesada. Para rechazo se creó exactamente una segunda reserva QA, sin despacho, se envió una cotización de prueba de $1.00 al buzón controlado, y Admin pasó a `Quoted`. Abrir Decline Ride en otra pestaña no mutó el estado. Una acción deliberada la cambió a `Declined`; al recargar, la página mostró `Already processed` y Admin siguió `Declined`. El propietario confirmó que el evento Calendar de la reserva aceptada aparece una sola vez. Esta evidencia proviene de observación manual del propietario; no se inspeccionaron datos personales ni se repitió el flujo. La solicitud con Maps mostró que las sugerencias de direcciones no estaban disponibles; P01 sigue abierto.

Infraestructura externa (2026-09-06): Cloudflare contiene una Page Rule activa `getstreex.com/*` → `https://rides.getstreex.com/$1` con 301. Se verificó públicamente por HTTPS y HTTP: ambos redirigen a Rides y el destino responde 200 desde Vercel. Es una configuración externa, no un cambio de código ni una redirección a Passenger.

Prompt reutilizable:

> Continúa en main desde docs/HANDOFF.md, docs/ROADMAP.md y la tarjeta indicada de docs/EXECUTION_PLAN.md. Ejecuta solo la siguiente tarea o subpaso habilitado, respeta sus exclusiones y puntos de parada, valida, actualiza el checkpoint y termina con commit/push del cambio aprobado. No reaudites todo ni ejecutes tareas en standby.

## Fuente de verdad y precedencia

- Instrucción nueva del propietario + guardrails de seguridad prevalecen.
- ROADMAP: único orden, estados, gates y mapping de las 27 recomendaciones.
- EXECUTION_PLAN: único conjunto de tarjetas, pruebas, exclusiones, commits y escaladas.
- HANDOFF: punto actual, evidencia y próxima acción; no crea otra cola.
- PROJECT_CONTEXT y guías técnicas: contratos por dominio, no prioridad alternativa.
- Auditoría y archive: evidencia histórica; sus prioridades o pasos obsoletos no gobiernan la ejecución.

Si el próximo ID aquí y ROADMAP difieren, resolver esa divergencia antes de editar código. Cuando se cierra un ID, mover ambos punteros en el mismo checkpoint. Leer históricos solo para una pregunta de evidencia concreta.

## Qué cambió en este checkpoint

- S01: `src/lib/analytics.ts`, el wiring raíz y `tests/analytics.test.mjs` contienen respuestas/previews antes de inicializar GA y sanearon ubicación/referrer de los eventos permitidos. Evidencia: 5 pruebas focalizadas passing; Prettier focalizado; `bun run check` (typecheck y build) passing; carga local de `/booking/accept?id=synthetic-booking-id` sin `gtag`, `dataLayer` ni script de Google Analytics. No se abrieron enlaces de clientes, no se consultó producción ni se inició telemetría desde una ruta pública para la verificación.

- [Auditoría original](audits/2026-09-05-audit.md) preservada en el repositorio, sin reescribir sus conclusiones ni prioridades históricas. [Cómo interpretarla ahora](audits/README.md).
- Un ROADMAP, un EXECUTION_PLAN y un HANDOFF activos para todos los productos; roadmaps/handoffs previos archivados o convertidos en referencia técnica.
- Corregidos hosting/backend, bootstrap/bypass obsoleto, estado de migración Pricing y descripciones “hidden” de Horizon.
- UX/UI elevado: diseño temprano UX00, responsive Rides explícito, Music/Passenger workstream propio y Clima como referencia.
- Horizon reevaluado en fuente e interfaz pública: reloj/puntaje/pausa, ranking y generación reproducible tienen valor más allá de skins. Sin implementación.
- Comercialización/altas, piloto drivers, billing y evaluación musical SaaS movidos a C01–C05 standby; seguridad actual sigue S05/R03/PA02/R04.

## Estado real por superficie

| Área           | Evidencia / situación                                                                           | Pendiente sin ambigüedad                                                         |
| -------------- | ----------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| Rides          | Landing, solicitudes, reviews y agenda existen; S01/S02 cerrados                                | Accesibilidad y responsive UX01/UX02; no hay fix aplicado por esta consolidación |
| Admin/Auth     | Auth/memberships DB; sin bypass                                                                 | S05 RLS/suspensión y QA directo, S06 configuración autorizada                    |
| Pricing        | Código y migración existentes/aplicados según auditoría                                         | P01–P08 + QA real; no llamar producción-ready por build verde                    |
| Calendar       | OAuth/free-busy/sync confirmed con evidencia histórica de producción                            | R01 duración/buffers y R02 recuperación; no duplicar integración                 |
| Passenger Lite | Music hero, rail, Accent, juegos locales y analytics semánticos implementados                   | PA01/PA02 y UX04/UX05; uso diario/tablet con validación por cambio               |
| Clima          | Climate Premium implementado; benchmark visual confirmado por propietario                       | Conservar jerarquía/atmósferas; pruebas de no regresión, no rediseño nuevo       |
| Music          | Music Reload implementado y fuente Spotify existente                                            | Calidad/estados aún mejorables, no “diseño terminado”; UX04                      |
| Around You     | 32 entradas/config local actual superseden handoffs de 8/19 lugares; enabled, Home-only en Lite | QA de campo específico B07/B02; no reactivar watchPosition ni GPS de históricos  |
| Horizon        | Canvas 2D/tres carriles, intro/game/results, QR tablet y records moderados                      | H01 corrección temporal; H02 UX/ranking; H03 piloto opcional; no reescritura     |
| SaaS           | Cimientos multi-tenant existen                                                                  | Comercialización explícitamente standby; no alta de nuevos conductores           |

## Evidencia reutilizable: no repetir sin motivo

Auditoría original del 2026-09-05, baseline c38d98f:

- 60 pruebas en 14 archivos passing; typecheck/build passing.
- Lint: 7 errores de formato y 6 warnings; CI inspeccionado fallaba en lint. No se arregla en este commit documental.
- Audit dependencias: 13 paquetes / 39 entradas de avisos; detalle/alcance en auditoría, no prueba de explotación real.
- Supabase leído: migraciones/tabla Pricing aplicadas, políticas y asesores. No repetir aplicación/reparación histórica. La autorización efectiva actual de Maps sigue sin confirmar.
- Payload vinculado y fechas Pricing reproducidos localmente; no se enviaron cotizaciones reales para la auditoría.
- Admin autenticado no fue recorrido end-to-end; tablet física, Spotify paired, backups y performance de campo no se certificaron de nuevo.

Consolidación actual:

- Solo inspección focal de Horizon/Clima/Music y documentación. No se repitieron tests/build/audit de la aplicación ni consultas Supabase.
- Horizon tuvo una partida de observación en navegador sin guardar/publicar score ni compartir tarjeta. Resultado mostró rank con leaderboard approved vacío, consistente con la diferencia de queries en fuente. No es benchmark de FPS.
- Passenger idle/rail observado; no se consiguió reabrir de forma fiable el detalle Clima/Music en esa sesión automatizada sin emparejar. Su valoración usa fuente y referencia explícita del propietario; no afirmar QA completo del reproductor ni inventar un fallo de tablet.
- Validación documental de cierre D00: 58 enlaces locales comprobados en 15 documentos; 27 recomendaciones trazadas y 46 IDs de trabajo (incluidos backlog/standby) con tarjeta o contrato de reactivación; copia de auditoría idéntica byte a byte; Prettier pasa en los 13 documentos activos seleccionados; git diff --check pasa. Diff de src/, public/, package.json, bun.lock y supabase/migrations vacío. No se ejecutó otra batería local del producto.

## Decisiones pendientes con parada localizada

- P04: tarifas reales/Hourly sin destino, stops, zonas superpuestas, positioning retorno, referral y overrides; no usar números temporales como precios aprobados.
- P08.1: cuándo una quote es enviada, cómo reservar/consumir promo y cómo recuperar fallo incierto de email.
- R01.1: duración/buffer/capacidad, holds y expiración.
- R02: restaurar eventos Google manualmente vs automático. Mantener decisión explícita, no inferir autoridad por un webhook.
- UX00/UX04/UX05/H02: aprobación visual de la región antes de implementación; referencia Clima no autoriza rediseñar todo.
- H01.1: scoreVersion y convivencia con récords legacy, sin borrarlos.
- PA02/O03/B07: dispositivos/credenciales/bridge requieren autorización y prueba real. No asumir capacidades físicas del navegador.

## Operación Passenger: no reiniciar por rutina

El historial registra beta analytics y pairing ya utilizados; no repetir Start beta measurement ni borrar cookies/storage para “limpiar QA”. Mantener la distinción sesión técnica / engagement / viaje confirmado.

Rutina previamente acordada: checkpoint semanal y renovación de pairing Passenger/Spotify cada 28 días desde la última fecha confirmada. No se revalidó en este checkpoint la fecha del último pairing; pedir/registrar esa fecha solo si corresponde mantenimiento, no crear recordatorios ni reemparejar hoy por defecto. Fully backup se prueba en dispositivo de repuesto/reinstalación autorizada, no arriesgando la única tablet operativa.

## Git y cierre de cambios

En este checkpoint el worktree inició limpio en `main`; `supabase/.temp/cli-latest` no tenía cambios. S01 incluye Analytics y sus pruebas. S02.2 incluye Booking y sus pruebas focalizadas. S02.3 queda cerrado con QA reportado por el propietario; no se modificó código, migraciones ni secretos para esta validación. La configuración de `BOOKING_RESPONSE_TOKEN_SECRET` permanece fuera del repositorio.

Identificar el commit documental por el mensaje `docs: consolidate STREEX execution roadmap and checkpoint`; no confundirlo con código implementado. Hash/push/CI de la entrega se informan al cerrar D00. Una CI roja por el lint histórico no significa que las correcciones S03 estén hechas.

Plantilla para cada actualización futura:

| Campo              | Registrar                                                                |
| ------------------ | ------------------------------------------------------------------------ |
| ID/subpaso cerrado | Alcance exacto, archivos y decisión aprobada                             |
| Evidencia          | Comandos/resultados, QA/browser/tablet, fechas/entorno, sin PII          |
| Persistencia       | Migración no requerida/preparada/aplicada; commit no equivale a aplicada |
| Git/CI             | Commit, push verificado y resultado real; deuda previa vs regresión      |
| Estado             | HECHA / VALIDACIÓN PENDIENTE / bloqueo concreto                          |
| Próximo ID/subpaso | Uno solo; dependencies resueltas y modelo/razonamiento                   |
| Límites            | Qué no tocar y siguiente punto de autorización                           |

## Retorno de Astra

No volver por cada task. G1 revisión con Astra solo si quedan conflictos transversales de alto riesgo o Terra no logra cerrarlos con evidencia. Final V01: F1–F5 verificadas, F6 realizado o diferido explícitamente, SaaS standby; entregar evidencia y pedir reauditoría read-only contra diagnóstico original, no implementación automática. Ver [condiciones completas](EXECUTION_PLAN.md#cuándo-debe-volver-astra).

## Seasonal Passenger exception — October 31 local checkpoint

The owner approved a local enhancement of the already-published Haunted Night edition: Midnight Hunt replaces Games only while Halloween is selected, plus discovery from existing Home/Idle accesses and a brief active-entry fog opening. This explicitly extends yesterday's Games exclusion. Work is isolated on `feat/passenger-midnight-hunt-local`, based on `f735685`; main and production stay unchanged pending real local screenshots, owner review and a separate publication authorization. See [Midnight Hunt implementation and local evidence](PASSENGER_MIDNIGHT_HUNT.md). This checkpoint does not close B01 or move the master next-task pointer.

Passenger follow-up (October 31, local review): published Midnight Hunt `04013f6` remains the main/production baseline. `fix/passenger-idle-home-hunt-entry` corrects the generic Idle exit to Home and highlights the existing Halloween game access. Checks and real local screenshots are recorded in the follow-up section of [Midnight Hunt](PASSENGER_MIDNIGHT_HUNT.md). Not pushed/merged/deployed; visual review precedes publication. Master roadmap pointer unchanged.

Passenger release authorization (October 31): owner approved publishing the idle-to-Home/game-entry follow-up and extending inactivity to five minutes while Halloween is selected. Test mode remains 15 seconds; removing Halloween restores normal configured timing. No permanent Games lock or game-duration change. Release uses the existing main/Git integration; scope and prior stable deployment are recorded in [Midnight Hunt](PASSENGER_MIDNIGHT_HUNT.md). No change to the master roadmap pointer.

Passenger lantern correction (October 31, publication authorized): spirits now reveal only inside the beam and require discovery before a deliberate collection tap; blind presses and drag release cannot score. Keyboard, pause, replay and deadline verified locally; 115 tests/4,556 assertions, TypeScript/build/focused lint pass. See the lantern section and actual local evidence in [Midnight Hunt](PASSENGER_MIDNIGHT_HUNT.md). This changes only the seasonal game and does not move the master roadmap pointer. Baseline before release: `0f8fdc1`; owner authorized commit/push/Production deployment.

Passenger seasonal follow-up (October 31): owner approved production publication of device-only Midnight Hunt Top 10 finish times, optional nickname and no immediately repeated hiding-place set. Scope remains seasonal; master roadmap/B01 unchanged. Validation and storage/rollback contract: [Midnight Hunt](PASSENGER_MIDNIGHT_HUNT.md#october-31--approved-local-leaderboard). No production schema/data/settings or Spotify changes.

Passenger seasonal exception — November 1 (local review): owner approved Utes Game Weekend with **Touchdown Drive and Rivalry Trivia**, independently selectable local games/Top 10s. Work is isolated on `feat/passenger-utes-game-weekend`, based on `9e09deb`; main/production remain unchanged pending the same screenshot review/publication gate. Uses the existing visualTheme JSON contract; no schema/backend/production config changes. B01/master next-task pointer unchanged. See [Utes implementation, sources and evidence](PASSENGER_UTES_GAME_WEEKEND.md).

Passenger local refinement — November 3: owner approved a broadcast-style Trivia graphic with Utah/BYU logos and mascot drawings. Added locally bundled official-source artwork to Trivia menu/intro and compact marks to its question header. Gameplay unchanged; 128 tests, TypeScript/build/focused lint and landscape local browser QA pass. Source provenance/adaptations and real screenshots are appended to [Utes report](PASSENGER_UTES_GAME_WEEKEND.md#november-3--rivalry-trivia-broadcast-graphics-local). Still on `feat/passenger-utes-game-weekend`; main/production and the master roadmap pointer remain unchanged pending publication authorization.

Passenger 2.0 — November 5 local checkpoint: owner approved incremental refinement. First client-only UX04 slice shares Spotify state across Home/Music/Idle, labels stale metadata, ignores superseded searches and cancels Music post-control waits on exit. No backend/pairing/Analytics semantics or cadence change; PA02/security gates and B01 remain open. Local validation: 137 tests/128,671 assertions, TypeScript, focused lint/build, landscape browser fixtures and screenshots. See [implementation, evidence and limits](PASSENGER_2_MUSIC_CONTINUITY.md). Branch `feat/passenger-2-music-continuity`, baseline main `3da529d` (Utes release published in the prior turn); this checkpoint is not pushed/merged/deployed. Next Passenger slice: UX05 Home/Idle focus/navigation, after this bounded review; master S05.1-R pointer unchanged.

Passenger 2.0 — November 6 local checkpoint: owner continued with UX05 Home/Idle. Scoped accessibility/navigation changes isolate the background and dim overlay, contain keyboard focus, avoid spurious Idle keyboard engagements, localize controls and fix existing compact-landscape clipping. Reversible on the same `feat/passenger-2-music-continuity` branch after `03407c8`; no push/merge/deploy. See [UX05 implementation, tests and evidence](PASSENGER_2_HOME_IDLE_ACCESSIBILITY.md). 143 tests/128,898 assertions, TypeScript/focused lint/build and mocked landscape browser checks pass; physical tablet/Spotify and assistive-technology QA remain pending. Next Passenger block: measure rendering and network on the actual device before optimization. S05.1-R remains the master next-task pointer; PA01/PA02 and B01 stay open.

## Passenger — actualización de estado, 2026-11-28

El propietario confirmó que la versión publicada «perfectamente funcionó» y que está conforme con el sistema. La confirmación es general: no documenta por sí sola cada estado de Spotify, una desconexión, una jornada prolongada ni una prueba formal de accesibilidad.

- **UX04, parcial publicada:** continuidad Music entre Home/Music/reposo, búsquedas y manejo de respuestas tardías, commit `03407c8`, incluido en `07251b0`. No declarar UX04 completa; revisar estados de Music y recuperación según el alcance que se apruebe.
- **UX05, parcial publicada:** foco, salida de reposo, dim, textos y formato horizontal compacto, commit `07251b0`. No declarar UX05 completa; quedan comprobaciones específicas de dispositivo, accesibilidad y recuperación.
- **Evidencia previa del release:** `07251b0` integrado en `main` de `juangaudino/streex-rides`; deployment Production de GitHub `7751890853`, Vercel success y checks Quality y Database Security success. El dominio sirvió el bundle con las mejoras. Resultado de la sesión de publicación, no una consulta nueva del estado remoto. Las entradas anteriores de “local/no publicado” describen sus checkpoints históricos y quedan supersedidas para este release.
- **Verificación:** 143 tests y build en el checkpoint local documentado; el propietario confirmó funcionamiento general después de publicarlo. No presentar esos resultados como prueba de FPS, memoria, todos los escenarios de Spotify o recuperación física de Fully.
- **Orden Passenger acordado para la temporada alta:** (1) actualización documental; (2) revisión de estados de Music y escenarios concretos de recuperación; (3) medición en la tablet real antes de decidir optimizaciones de rendimiento; (4) revisión de exactitud y utilidad de Analytics (PA01). Conservar identidad visual, música protagonista y cadencias existentes. No reiniciar mediciones ni borrar datos/almacenamiento por rutina.
- **Siguiente paso Passenger:** diagnóstico acotado de Music y sus estados, read-only primero, sin cambiar pairing, credenciales, backend ni producción por el hecho de completar esta actualización. El siguiente puntero maestro global S05.1-R no se modifica; PA01, PA02 y B01 no se cierran ni se reordenan como consecuencia de esta nota.

Passenger Music — diagnóstico 2026-11-29: completada revisión de estados y recuperación, exclusivamente lectura y pruebas simuladas. 30 tests/1.149 assertions existentes y 4 pruebas temporales/10 assertions pasan; sin conexión a servicios reales. Se identificaron mensajes ambiguos, potencial de 204 frente a resultados deshabilitados, clasificación del dispositivo restringido y falta de timeout explícito en token refresh; son riesgos/simulaciones, no incidentes reales confirmados. Pairing de tablet: 30 días desde creación, distinto del refresh token Spotify; no se conoce fecha real del último pairing. Informe, límites y propuesta: [Music recovery review](PASSENGER_MUSIC_RECOVERY_REVIEW.md). En ese checkpoint no se habían implementado correcciones; el puntero entonces vigente era S05.1-R. El puntero actual es S05.3-R. Próximo paso Passenger: medir rendimiento en la tablet y revisar Analytics después de liberar el gate G0.

Passenger Music — estados de Spotify (2026-11-29): se integró PR #1 (`b42c9da`) a `main`. La UI distingue pairing requerido, Spotify no conectado y falta de dispositivo activo; resultados sin dispositivo muestran una instrucción localizada. GitHub Actions Quality (typecheck, lint, suite y build) y Database Security terminaron `success`; Vercel Production `dpl_BuXYhneBUKZaLdoq8MfW3nF954eZ` quedó `READY` con alias `rides.getstreex.com`. `/passenger` en Production respondió 200 y su bundle contiene las tres cadenas verificadas. Validación local focalizada: 33 tests/1.157 assertions, Prettier, `git diff --check` y transpilación Bun pasan; los procesos locales de typecheck/ESLint/build se quedaron sin salida, pero sus equivalentes remotos pasaron. No se tocaron pairing, tokens, polling ni comandos de Spotify. Falta QA visual/funcional estacionado en la tablet; esta publicación no cierra UX04/UX05 ni el diagnóstico global de Music. El puntero global actual es S05.3-R.

## S05 — verificación y contención Production, 2026-11-29

- El acceso del conector a Rides (`qoxczvfthlhwymygdsvi`) quedó habilitado y el proyecto está `ACTIVE_HEALTHY`.
- Inspección read-only de `public`: las cinco tablas operativas objetivo existen y tenían RLS activado; `anon` y `authenticated` tenían grants `SELECT/INSERT/UPDATE/DELETE`. Sus policies autenticadas permitían a miembros con `status <> 'suspended'` gestionar filas, lo cual incluía el estado `invited`. Solo había dos membresías `active`; no se leyeron user IDs ni datos de clientes.
- Se aplicó la migración `restrict_sensitive_table_api_access`; Supabase la registró como `20261129205829`. Post-check: 0 grants DML cliente, 0 policies de `anon`/`authenticated`, RLS en las 5 tablas, 20 grants DML y 5 policies de `service_role` conservados. No se escribieron filas operativas.
- El script focalizado `supabase/tests/restrict_sensitive_table_api_access.test.sql` se ejecutó contra Production y pasó. Al hacer la comparación, se corrigió el fixture/test local para modelar RLS y conservar las policies `service_role`; la versión anterior contaba todas las policies y no reflejaba el estado real.
- Storage permitía `status <> 'suspended'` y no comprobaba `tenants.status`; esto dejaba operaciones directas a invitaciones y a espacios suspendidos/archivados. La corrección `20261129234107_restrict_storage_lifecycle_access` se aplicó después de CI aislado: 4 policies autenticadas (SELECT/INSERT/UPDATE/DELETE) requieren membership `active` y tenant no suspendido/archivado; tenant `draft` conserva edición para setup y `platform_admins` conserva el bypass previsto. El bucket `tenant-assets` sigue público; sus URLs descargables no se revocan al suspender.
- CI run Quality `46319689898` y Database Security `46319689960` pasó tras separar UUID sintéticos por estado. El primer test detectó una sintaxis del helper y el segundo una identidad incorrecta del escenario; ambos se corrigieron antes del run verde. El pre-merge run `46319689960` probó denegaciones y operaciones permitidas en fixture PostgreSQL, no en usuarios reales.
- Revisión estática focalizada: funciones Admin de bookings, settings, calendar, availability, Pricing y tenant pasan por `assertAdminAccess`/`requireSuperAdmin`, incluyendo wrappers server-side; OAuth completion valida estado firmado, nonce vigente y no consumido. Los handlers de booking/review/analytics/score son públicos por diseño y requieren su QA de abuso/contrato en sus tarjetas propias. No se enviaron solicitudes reales en este paso.
- El security advisor todavía informa 13 tablas con RLS sin policies (deny-by-default para roles cliente; revisar solo con justificación por tabla) y leaked-password protection desactivada. S06 sigue pendiente. S05/G0 continúa parcial hasta QA de Data API, Storage y endpoints con una identidad sintética autorizada; no leer ni usar filas, tokens, perfiles o archivos reales para simular.
- Sync obligatorio del repo: la migración local debe usar la versión remota `20261129205829_restrict_sensitive_table_api_access.sql`; no crear otra migración ni volver a aplicarla. No tocar datos, memberships, tokens ni uploads reales durante QA.
