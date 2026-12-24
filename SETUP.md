# Cómo probar el prototipo

1. Abre una terminal en esta carpeta y corre:
   ```
   rojo serve
   ```
   Déjalo corriendo (es un servidor local, no se cierra solo).

2. Abre **Roblox Studio** y crea un lugar nuevo vacío ("Baseplate").

3. En Studio, ve a la pestaña **Plugins** → botón **Rojo** → **Connect**.
   Debería conectarse al `rojo serve` que dejaste corriendo y vas a ver aparecer
   dos pistas (`Track1` y `Track2`) en el Workspace automáticamente.

4. Para probar la mecánica de 2 jugadores tú solo: en Studio usa el botón
   **Play** → la flechita de al lado → **Start** con **"Play Here"** o mejor,
   usa el modo **"Test" → "Clients and Servers" (2 clientes)** en la pestaña
   Test. Así se abren dos ventanas simulando dos jugadores en el mismo server local.

5. Controles: tecla **R** o el botón en pantalla "REBOBINAR" para rebobinar.
   - Te regresa ~3 segundos atrás si caíste.
   - Tiene un cooldown de 9 segundos (ajustable en `src/ReplicatedStorage/Config.lua`).
   - Al usarlo, la plataforma equivalente en la pista de tu compañero parpadea
     1 segundo en rojo como advertencia y luego desaparece para siempre.

6. Cada vez que edites un archivo `.lua` en VS Code y lo guardes, con `rojo serve`
   corriendo y Studio conectado, los cambios se sincronizan solos (no hace falta
   copiar y pegar código a mano).

## Qué ajustar primero jugando

- `RewindCooldown` en `Config.lua`: si se siente muy fácil o muy lento, cambia el número.
- `WarningSeconds`: cuánto dura el parpadeo de advertencia antes de que la plataforma desaparezca.
- `TrackLength`: cuántas plataformas tiene cada pista.
