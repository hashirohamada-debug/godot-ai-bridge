# Direção de arte e pipeline — BIO//ARENA (.io 3D)

## Direção visual definitiva
A apresentação é de jogo .io: câmera elevada ortográfica/inclinada, arena aberta, personagens legíveis de cima, cores claras e contrastantes, poucos elementos de cenário e HUD enxuto. Não usar câmera de plataforma/terceira pessoa orbital nem estética de Gorilla Tag.

A criatura principal continua sendo um alienígena simbionte de corpo mole, com silhueta própria, tentáculos e metamorfose. A arte deve simplificar formas e materiais para que o personagem seja reconhecido em tamanho pequeno e mantenha bom desempenho no Android.

## Skins
- ABISSAL: placas laterais e acento ciano.
- ESPORO: coroa orgânica e acento verde.
- GLACIAL: cristais e acento azul-gelo.
- MAGMA: cristas e acento laranja/vermelho.
- VAZIO: anéis orbitais e acento violeta.
- ÁUREO: crista e acento dourado.

As variantes atuais são protótipos procedurais em scripts/player.gd, não modelos GLB independentes.

## Animação
- Locomoção procedural, squash/stretch, corrida, salto, aterrissagem e feedback de absorção.
- Seis tentáculos segmentados com oscilação em fases diferentes.
- Próximo passo: rig original em Blender/GLB, blend shapes e clipes próprios; usar ChainIK/FABRIK nativo Godot 4.6+ para tentáculos quando o rig estiver pronto.
- Referências: Smitner-Studio/tentacle-arm-showcase (MIT, técnica FABRIK) e BaconEggsRL/procedural-animation (correntes e corpos flexíveis; validar licença antes de portar).

## Shaders e efeitos
- Avaliar shaders individuais de gdquest-demos/godot-shaders (toon, outline, dissolve, shockwave).
- Avaliar Tentacles VFX (Godot 4.7+, Forward+ recomendado; licença permite uso dentro do produto, mas não redistribuição isolada).
- Preferir materiais simples e poucos passes no Android; medir antes de ativar outline, transparência, glow ou partículas.

## Pipeline
1. Bloquear a câmera e validar a silhueta do player vista de cima.
2. Criar modelo base com topologia limpa, rig e cadeias de tentáculos no Blender.
3. Produzir skins modulares com diferenças de silhueta e não só troca de cor.
4. Exportar GLB com LODs, texturas comprimidas e materiais otimizados.
5. Testar importação, animação, memória e FPS no Godot Android.
6. Confirmar licença comercial de cada asset antes de incluir no jogo.

## Limites atuais
Nenhum modelo GLB/FBX externo foi importado nesta revisão. A câmera e a apresentação da arena foram alteradas no código da ponte; a validação visual e de toque ainda depende de executar no Godot Android.
