# Ferramentas ativas — BIO//ARENA (.io 3D)

## Direção
Arena .io 3D com câmera ortográfica elevada, leitura clara, coleta/crescimento, disputa entre criaturas e controles móveis simples. O personagem simbionte e a metamorfose são a identidade própria do jogo.

## Sistemas usados
- Câmera: Camera3D ortográfica elevada, com acompanhamento suave e zoom conforme crescimento.
- Movimentação: CharacterBody3D, aceleração/inércia e movimento relativo aos eixos fixos da arena.
- Controles Android: joystick esquerdo de movimento e botões de ação; não adicionar um segundo plugin de câmera.
- Pooling: orbes coletáveis reaproveitados.
- Skins: acessórios e materiais procedurais; FastNoiseLite/NoiseTexture2D nativos.
- Animação: squash/stretch, locomoção e seis tentáculos segmentados animados.
- Persistência: ConfigFile em user://bio_arena_progress.cfg.

## Repositórios candidatos (não são dependências já instaladas)
- Agarust: referência de massa, absorção e servidor autoritativo para jogo .io.
- godot-3d-multiplayer-template: referência de lobby/sessões e multiplayer 3D.
- GodotIK / IK nativo Godot 4.6+: referência para rig e tentáculos.
- godot-shaders: selecionar outline, toon e efeitos pontuais.
- Tentacles VFX: candidato de VFX, condicionado a compatibilidade com renderer e licença.

## Fora do conjunto ativo
FastPool, SaveKit, VesperaFX, Voxel Destruction e Simple State Machine não são dependências do gameplay atual. Não habilitar addons duplicados de câmera ou joystick.

## Regras
1. Confirmar licença e compatibilidade com Godot 4.8.
2. Preferir GDScript e recursos nativos para manter exportação Android simples.
3. Não integrar GDExtension/C++ sem binário Android testado.
4. Medir desempenho em aparelho real antes de manter shaders, transparência ou partículas.
5. A ponte GitHub aplica arquivos, mas não executa Godot: o teste no editor Android é obrigatório.
