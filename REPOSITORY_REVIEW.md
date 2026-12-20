# Revisão técnica de repositórios — BIO//ARENA (.io 3D)

## Direção definitiva
O jogo é um .io 3D de arena, não um jogo de plataforma nem uma cópia de Gorilla Tag. A apresentação segue a leitura visual dos .io: câmera elevada fixa, arena aberta e legível, personagens reconhecíveis à distância, cores fortes, HUD enxuto, coleta/crescimento e competição. A criatura simbionte, as skins, tentáculos e metamorfose continuam sendo a identidade original.

## Mudanças já gravadas na ponte
- scripts/player.gd: câmera orbital substituída por câmera ortográfica elevada/inclinada, fixa em relação ao mundo e acompanhando o jogador; zoom suave aumenta com o crescimento; movimento usa os eixos da arena.
- scripts/world.gd: ambiente mais claro e simples, sem fog/glow e sem sombras dinâmicas; piso e marcações com paleta mais legível; controles touch simplificados para um joystick de movimento, sem joystick de câmera.
- Mantidos: criatura simbionte 3D, skins com silhuetas próprias, tentáculos animados, corrida, salto, absorção, crescimento, bots locais, ranking e salvamento local.
- Ainda não validado no motor: a ponte GitHub grava os arquivos, mas não executa Godot nem confirma renderização/toque no Android.

## Repositórios e ferramentas avaliados

| Área | Repositório / ferramenta | Uso previsto | Situação / cautela |
|---|---|---|---|
| Loop .io e multiplayer | https://github.com/jerryshell/agarust | Estudar massa, sprint com custo, absorção e arquitetura autoritativa Godot 4 + Rust + WebSocket + SQLite. | Referência mais próxima do loop .io. Não copiar o projeto inteiro; avaliar licença e protocolo antes de portar. |
| Multiplayer Godot 4 | https://github.com/devmoreir4/godot-3d-multiplayer-template | Estudar sessões, sincronização, inventário/equipamentos, skins e servidor dedicado. | Referência para fase multiplayer; validar scripts, licença e compatibilidade Android antes de integrar. |
| Networking / arena | https://github.com/ezrafrost/multiplayer-game-server | Estudar simulação autoritativa no servidor, UDP e separação cliente/servidor. | Projeto de aprendizado em desenvolvimento; sem previsão de copiar implementação diretamente. |
| IK 3D | https://github.com/monxa/GodotIK | Alternativa para cadeias de tentáculos e múltiplos effectors. | MIT, mas é GDExtension/C++; binários e build Android precisam ser comprovados. |
| IK nativo | Godot 4.6+ ChainIK3D / FABRIK3D | Rig de tentáculos sem plugin externo. | Preferência para reduzir dependências e risco no Android. https://godotengine.org/article/inverse-kinematics-returns-to-godot-4-6/ |
| Animação procedural | https://github.com/Smitner-Studio/tentacle-arm-showcase | FABRIK, restrições de comprimento e onda viajante para tentáculos. | MIT; referência técnica 2D/pixel art, não copiar como solução 3D pronta. |
| Animação procedural | https://github.com/BaconEggsRL/procedural-animation | Correntes, corpos flexíveis e FABRIK em Godot 4.7. | Avaliar licença antes de portar; referência, não dependência atual. |
| Shaders estilizados | https://github.com/gdquest-demos/godot-shaders | Toon, outline, dissolve, shockwave e efeitos estilizados. | Biblioteca de referência; escolher shaders individuais e medir custo no Android. |
| VFX de gosma | https://godotassetlibrary.com/asset/viH5mF/tentacles-vfx | Goo, tentáculos e splashes animados em shader. | Godot 4.7+, recomenda Forward+; licença permite uso no produto mas proíbe redistribuir/vender o pacote isoladamente. |
| Controller 2D top-down | https://github.com/CodingQuests/godot-top-down-controller | Referência de aceleração, dash, feedback de câmera e squash/stretch. | É 2D e não deve substituir o controller 3D do jogo. |

## Regras de licença e integração
- Não usar assets CC-BY-NC-SA em um jogo que possa ser comercializado.
- Confirmar licença no próprio repositório antes de copiar qualquer código ou asset.
- Não importar plugins GDExtension/C++ sem confirmar build Android e ABI.
- Não adicionar plugins de joystick/câmera em paralelo aos controles existentes.
- Portar somente módulos necessários; manter créditos e avisos exigidos pela licença.

## Sistemas ativos
- CharacterBody3D com aceleração, inércia, corrida, salto e animação procedural.
- Câmera ortográfica elevada, fixa e com zoom gradual por crescimento.
- Criatura simbionte, seis skins procedurais, acessórios e tentáculos segmentados.
- Arena circular, orbes com pooling, XP, níveis, bots locais, ranking e limite de arena.
- Persistência local via ConfigFile.
- Um joystick touch para movimento e botões de ação.

## Próximas etapas
1. Validar câmera e controles no Godot Android; ajustar ângulo/zoom e safe areas conforme a tela.
2. Refazer a leitura visual do player visto de cima: silhueta, orientação da face, proporções e sombra/contorno sem excesso de polígonos.
3. Trocar bots de órbita previsível por IA de coleta, fuga e perseguição; calibrar crescimento e absorção por massa.
4. Implementar multiplayer real com autoridade do servidor, interpolação e reconexão; bots locais não contam como multiplayer.
5. Criar rig GLB original e migrar tentáculos para ChainIK/FABRIK nativo quando houver skeleton.
6. Medir FPS, draw calls, memória e aquecimento em Android antes de ativar VFX/shaders caros.
