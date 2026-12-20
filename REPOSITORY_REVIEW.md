# Revisão técnica de repositórios — BIO//ARENA

Este documento separa referências avaliadas de dependências realmente incorporadas. Os repositórios externos foram pesquisados e avaliados; não foram clonados integralmente para dentro do projeto.

## Decisões de integração

| Área | Referência | Decisão |
|---|---|---|
| Movimento/câmera 3D | https://github.com/Jeh3no/Godot-Third-Person-Controller | Estudar padrões de aceleração, estados e câmera; não substituir o controlador próprio, pois a movimentação original é requisito do jogo. |
| Movimento/combate 3D | https://github.com/gdquest-demos/godot-4-3d-third-person-controller | Referência MIT para arquitetura de personagem e feedback; não importar o personagem/cartoon, que não combina com o simbionte. **Correção de licença:** os modelos e texturas do GDQuest estão sob CC-BY-NC-SA 4.0 (não comercial); não podem entrar num jogo comercial. Apenas o código-fonte é MIT. Portanto, não importar os modelos. |
| Personagens 3D | https://github.com/gdquest-demos/godot-4-3D-Characters | **Não usar os modelos**: licença dos assets CC-BY-NC-SA 4.0, incompatível com lançamento comercial. Código MIT pode ser estudado separadamente. |
| Customização de personagem | https://github.com/LordVasilescu/character-customizer-godot | Não copiar: o README declara todos os direitos reservados. Usar apenas como referência conceitual de catálogo data-driven. |
| Joystick Android | https://github.com/ElVrallan/touch_controls_pro | Código MPL-2.0 já estava espelhado nesta ponte. A implementação atual mantém controles próprios com índices de toque independentes; o addon fica fora do manifesto ativo até integração e teste no Android. |
| Joystick alternativo | https://github.com/Repechul/Virtual-Joystick-DX | Não incorporar sem validar licença, API e compatibilidade com o projeto atual. |
| Multiplayer 3D | https://github.com/devmoreir4/godot-3d-multiplayer-template | Referência para sessões, inventário e personagens; não copiado ainda. A arena atual usa bots locais, não rede online. |
| Multiplayer autoritativo | https://github.com/CodingQuests/godot-multiplayer-starter | Referência prioritária para servidor autoritativo, previsão do cliente e reconciliação; ainda precisa de integração e servidor. |
| Personagem/controle 3D | https://github.com/MacdonaldRobinson/godot4-3d-characters | Referência de controle e joystick; não substituir o player atual sem testes de compatibilidade.
| Pooling | addon FastPool que estava nesta ponte | Substituído por pooling simples e específico dos orbes no gameplay; não é dependência ativa. |
| Pós-processamento | VesperaFX que estava nesta ponte | Fora do escopo visual atual; não carregar shaders de pixelização/dithering sem decisão de direção artística. |
| Salvamento | SaveKit que estava nesta ponte | A progressão atual usa ConfigFile nativo em user://; plugin extra não é necessário. |
| Destruição voxel / state machine | addons locais anteriores | Não usados no loop atual; não fazem parte do manifesto ativo. |

## Sistemas ativos no projeto

- Controlador CharacterBody3D original preservado: aceleração, desaceleração, salto, corrida, câmera orbital e animação procedural.
- Personagem simbionte construído em GDScript, com seis silhuetas de skin, paletas, acessórios exclusivos, textura orgânica procedural, squash/stretch e seis tentáculos segmentados com oscilação animada.
- Arena IO com coleta, XP, evolução de tamanho, bots, ranking local e limites de arena.
- Pool reutilizável de orbes para evitar criar/destruir nós a cada coleta.
- Persistência local de pontuação, nível, XP, skin e forma via ConfigFile.
- Controles multitouch próprios: stick esquerdo de movimento, gesto/stick direito de câmera e botões de ação.

## Critério para adicionar novos repositórios

1. Godot 4.x compatível (preferência por 4.8).
2. Licença explícita e adequada para jogo comercial.
3. Importar somente o módulo necessário, nunca substituir o projeto inteiro.
4. Não duplicar controles, câmeras, InputMap ou sistemas de movimento existentes.
5. Testar no Android antes de manter no manifesto ativo.

## Pendências reais (não fingir que estão prontas)

- Multiplayer online real com servidor autoritativo, salas e reconexão.
- Produzir/importar modelos 3D originais (GLB) com rig próprio, blend shapes e animações autorais; ainda não há pacote de modelos externos binários integrado.
- Evoluir tentáculos para IK/FABRIK 3D com alvos dinâmicos e criar clipes autorais de idle, corrida, salto, aterrissagem, absorção e transformação.
- Teste real de joystick, câmera, desempenho, importação de textura e compilação no Android.

## Limitação de validação

As alterações são gravadas pela ponte GitHub. A compilação e o teste de toque/renderização precisam ser confirmados no editor Godot Android; a ponte não executa o motor.
