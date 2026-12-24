# Rebobinada Compartida (Shared Rewind)

## Problema (How Might We)
¿Cómo podríamos diseñar un obby con una mecánica central simple y vistosa, que genere clips compartibles, sea divertida para jugar con un amigo, y se pueda prototipar rápido aprendiendo Luau sobre la marcha?

## Dirección recomendada
Obby cooperativo para 2 jugadores. Cada jugador corre su propio camino de plataformas. Cada uno tiene un botón de "rebobinar" que lo regresa unos segundos en el tiempo si cae — pero el costo no lo paga él: **la plataforma que se destruye para siempre es la del otro jugador**, en el punto equivalente de su recorrido. Salvarte a ti mismo puede arruinar a tu compañero, lo que genera tensión, risas y decisiones tácticas ("¿rebobino ahora o aguanto para no perjudicarlo?").

Es la fusión de dos ideas: el riesgo/recurso del rewind y el caos social del "Mirror Duo". El reto principal no es de diseño sino de ingeniería (sincronizar a dos jugadores), que conviene resolver primero en un prototipo chico.

## Mecánica de advertencia y límite (decidido)
- **Advertencia de último segundo:** justo antes de que la plataforma del compañero desaparezca (no con anticipación larga), debe parpadear o vibrar con fuerza durante ~1 segundo. Da emoción tipo "casi me salvo / casi me arruinan" y es el momento más "clipeable".
- **Límite de uso del rewind:** por **recarga de tiempo (cooldown)**, no por cantidad fija de usos. Esto mantiene el ritmo constante del juego en vez de que alguien se quede sin recursos a mitad de nivel.

## Supuestos clave a validar
- [ ] Jugar en pareja es viable para probarlo (dos cuentas/pestañas o un amigo disponible) — probar apenas haya un prototipo jugable.
- [ ] El "robo de plataforma" con advertencia de último segundo se siente divertido y no injustamente frustrante — solo se sabe jugándolo con alguien real.
- [ ] RemoteEvents/networking de Roblox es aprendible sin bloquear el proyecto — validar construyendo el prototipo mínimo primero.
- [ ] El cooldown de rewind necesita afinarse jugando (ni muy corto que no haya riesgo, ni muy largo que frustre).

## Alcance del MVP (prototipo pequeño)
**Incluye:**
- 1 nivel corto (5-8 plataformas por jugador) solo para probar la mecánica, no la dificultad.
- Rebobinado individual con cooldown (recarga de tiempo).
- Advertencia visual/de último segundo antes de destruir la plataforma del compañero.
- Destrucción de la plataforma equivalente en el camino del compañero.
- Respawn simple si ambos caen (sin penalización dura todavía).

**No incluye (por ahora):**
- Más de 2 jugadores — complica el sync sin aportar al test del core.
- Niveles temáticos, arte pulido o música — es ruido antes de saber si la mecánica funciona.
- Sistema de puntuación/leaderboard — eso es capa social, viene después de validar que el core se siente bien.
- Modo un jugador — la gracia está en el co-op; un modo solo diluye el enfoque del prototipo.

## Preguntas abiertas
- ¿Qué tan largo debe ser el cooldown por defecto para el primer playtest? (punto de partida sugerido: probar con algo como 8-10s y ajustar jugando)
- ¿La advertencia debe incluir sonido además de lo visual, para que se sienta aún en clips sin atención al detalle visual?

## Próximo paso
Instalar Roblox Studio + Rojo para empezar a construir el prototipo (siguiente fase: planning/implementación).
