# Rebobinada Compartida: cómo probar y ajustar

## Probar

1. En una terminal, en esta carpeta: `rojo serve`. Si cambió `default.project.json`, ciérralo y ábrelo otra vez.
2. En Studio: pestaña **Plugins** → **Rojo** → **Connect**.
3. **Solo:** pulsa Play, entra al círculo de un portal y espera 12 segundos: empiezas contra el fantasma.
   **En pareja:** pestaña **Test** → **Clients and Servers** con 2 clientes, y lleva a los dos al mismo portal.

Al arrancar, los paisajes se generan uno por uno. Mientras tanto, el portal dice "Preparando el nivel...".

## Cómo se juega

- Gana quien llegue primero a la META tres veces.
- Si caes, tienes 1 segundo para pulsar **R**: vuelves unos 3 segundos atrás y tu rival pierde un momento la
  plataforma que tiene delante. Si no pulsas, retrocedes 3 plataformas.
- Cuando alguien rebobina, los obstáculos retroceden en las dos pistas.

- Ganar una partida suma una victoria y alarga tu racha (🔥 sobre el personaje). Perder o abandonar la rompe.
  Contra el fantasma también cuenta; para que no, pon `GhostWinsCount = false` en `Config.lua`.

| Nivel | Plataformas | Regla propia |
|---|---|---|
| Valle del Reloj | Neón | Péndulos, agujas y láser |
| Volcán Inquieto | Roca; las naranjas se hunden | La lava sube cada 11 segundos; rebobinar la baja |
| Glaciar Roto | Hielo; las claras se rompen | Rebobinar repara el hielo |

## Qué archivo toca qué

- `ReplicatedStorage/Config.lua`: tiempos, castigos y fantasma.
- `ReplicatedStorage/Sounds.lua`: música y ambiente del lobby, la espera y cada nivel.
- `ReplicatedStorage/Levels.lua`: los niveles y el recorrido de cada uno. Arriba explica cada campo.
- `ReplicatedStorage/Ambience.lua`: luz, cielo y colores de cada ambiente.
- `ServerScriptService/LandscapeThemes.lua`: forma y materiales de cada paisaje.
- `ServerScriptService/Match.lua`: la partida. `Lobby.lua`: la plaza y los portales. `Ghost.lua`: el rival fantasma.
- `ServerScriptService/Scores.lua`: guarda victorias y rachas. `Leaderboard.lua`: la tabla de la plaza.
  `Visuals.server.lua`: la racha sobre cada personaje.
- `StarterPlayerScripts/Obstacles.client.lua`: los obstáculos.

### Agregar un nivel

1. En `Levels.lua` copia un bloque; cambia `id`, `name`, `rule`, `origin` (a 4000 studs de los demás) y `path`.
2. En `LandscapeThemes.lua` agrega un tema con el mismo `id`.
3. En `Landscape.lua` agrega el `id` a `BUILD_ORDER` y a `AMBIENCE_OF`.
4. En `Sounds.lua` agrega su música con el mismo `id`.

El portal aparece solo en el lobby.

## Ver o guardar los paisajes sin dar Play

En la barra de comandos de Studio (Ver → Barra de comandos):

```lua
require(game.ServerScriptService.Landscape:Clone()).preview("Volcano")
```

Nombres: `"Lobby"`, `"Clock"`, `"Volcano"`, `"Ice"`. Sin nombre los genera todos.

- **Borra todo el Terrain del lugar** antes de generar.
- **Antes de publicar**, ejecútalo sin nombre y guarda el lugar: así los niveles ya vienen listos y nadie espera.
- Si después cambias un paisaje, repite el paso. Para volver a generarlos en cada Play, borra la carpeta
  `Landscapes` del Workspace.

## Al publicar

- Máximo de jugadores por servidor: **8 a 10** (tres partidas a la vez y gente en el lobby).
- Cada nivel tiene una partida a la vez por servidor.
- Las victorias y rachas se guardan solas en el juego publicado. Para probar el guardado en Studio, publica
  primero y activa **File → Experience Settings → Security → Enable Studio Access to API Services**.
  Los jugadores de prueba de "Clients and Servers" nunca se guardan.
