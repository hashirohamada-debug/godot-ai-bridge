# Ferramentas ativas do jogo

O jogo mantém apenas sistemas necessários ao loop atual e compatíveis com Android/Godot 4.x.

## Sistemas usados

- **Movimentação:** controlador próprio em `scripts/player.gd`, preservando aceleração, inércia, salto, corrida e câmera em terceira pessoa.
- **Controles móveis:** stick de movimento, controle de câmera separado e botões multitouch implementados no `scripts/world.gd`. Não habilitar outro plugin de joystick em paralelo.
- **Pooling:** os orbes coletáveis são reaproveitados em vez de instanciados e destruídos continuamente.
- **Skins:** materiais e acessórios procedurais do simbionte; a textura de pele usa FastNoiseLite/NoiseTexture2D nativos do Godot.
- **Persistência:** `ConfigFile` nativo salva progresso e aparência em `user://bio_arena_progress.cfg`.

## Fora do manifesto ativo

FastPool, SaveKit, VesperaFX, Voxel Destruction e Simple State Machine foram retirados do conjunto de arquivos que a ponte aplica ao projeto. Não são dependências do gameplay atual. O código-fonte histórico ainda pode existir no repositório da ponte, mas não é enviado ao projeto Godot pelo manifesto.

## Política

Não importar um addon só porque existe. Cada dependência precisa resolver um problema real, ter licença verificável, não duplicar sistemas existentes e passar por teste no Android.
