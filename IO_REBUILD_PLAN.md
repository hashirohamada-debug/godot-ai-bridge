# Plano de reconstrução — BIO//ARENA

## Identidade
Jogo .io 3D de arena. Câmera elevada ortográfica/inclinada, visão ampla e clara, criaturas pequenas e legíveis, coleta e crescimento, ranking e disputa. A criatura simbionte, skins, tentáculos e metamorfose são originais do projeto.

## Primeiro bloco gravado na ponte
- Câmera orbital substituída por câmera ortográfica elevada e fixa em relação ao mundo.
- Movimento alinhado aos eixos da arena, sem depender da rotação da câmera.
- Zoom progressivo suave conforme o nível/crescimento.
- Ambiente simplificado e claro, sem fog, glow ou sombras dinâmicas.
- Controles touch reduzidos a um joystick de movimento; gestos não controlam mais a câmera.
- Mantidos coleta, XP, crescimento, bots, ranking, skins e metamorfose.

## Próximos blocos
1. Testar câmera e joystick em Android; corrigir enquadramento, orientação do personagem e safe areas.
2. Refazer player para leitura de cima, mantendo alienígena de corpo mole e animações próprias.
3. Melhorar IA dos bots e equilíbrio de massa/crescimento.
4. Adicionar multiplayer online com autoridade do servidor e interpolação.
5. Criar rig GLB e animação IK de tentáculos; otimizar LOD, materiais e VFX.
6. Fazer teste de FPS, memória e aquecimento em aparelho real.

## Referências
- https://github.com/jerryshell/agarust — loop de massa/absorção e arquitetura de servidor para jogo inspirado em Agar.io.
- https://github.com/devmoreir4/godot-3d-multiplayer-template — sessões e sistemas multiplayer Godot 4.
- https://github.com/ezrafrost/multiplayer-game-server — simulação autoritativa e cliente Godot.
- https://github.com/monxa/GodotIK — IK 3D; validar extensão e binários Android.
- https://github.com/Smitner-Studio/tentacle-arm-showcase — FABRIK e ondas de tentáculos (MIT; demonstração 2D).
- https://github.com/BaconEggsRL/procedural-animation — animação procedural de correntes/corpos.
- https://github.com/gdquest-demos/godot-shaders — shaders 2D/3D estilizados.
- https://godotassetlibrary.com/asset/viH5mF/tentacles-vfx — VFX de gosma; conferir renderer e termos antes de integrar.
