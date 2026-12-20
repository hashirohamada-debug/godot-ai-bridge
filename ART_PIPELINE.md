# Direção de arte e pipeline de personagem — BIO//ARENA

## Alvo visual
Personagem principal: criatura simbionte/alienígena de corpo mole, reconhecível pela silhueta mesmo à distância. Evitar aparência de humano fantasiado, robô genérico ou simples troca de material.

## Skins atuais (primeira revisão de silhueta)
- ABISSAL: placas orgânicas laterais e acento ciano.
- ESPORO: coroa de espinhos e acento verde.
- GLACIAL: cristais nos ombros e acento azul-gelo.
- MAGMA: cristas dorsais e acento laranja/vermelho.
- VAZIO: anéis orbitais e acento violeta.
- ÁUREO: chifres/crista e acento dourado.

As variantes são montadas proceduralmente em `scripts/player.gd`. Não são ainda modelos GLB independentes; são uma etapa de direção de arte e prototipagem de silhuetas.

## Animação autoral atual
- Locomoção procedural existente: balanço de braços/pernas, inclinação, squash/stretch e resposta de aterrissagem.
- Seis tentáculos dorsais segmentados com oscilação em fases diferentes.
- Referência técnica: Smitner-Studio/tentacle-arm-showcase (MIT), que demonstra FABRIK, restrições de comprimento e onda viajante. O projeto usa uma implementação própria simplificada em 3D; o addon 2D original não foi copiado.

## Pipeline profissional desejado
1. Modelar o corpo base em Blender com topologia limpa e silhueta legível.
2. Criar rig com coluna flexível, braços, pernas e seis cadeias de tentáculos.
3. Criar blend shapes: compressão, expansão, impacto, sorriso/mandíbula e transformação. O protótipo atual já tem deformação procedural simplificada.
4. Produzir clipes: idle, walk/run, sprint, jump, fall, land, absorb, hit, morph e emotes.
5. Criar skins como variações modulares: materiais PBR, máscaras, placas/cristas e acessórios com limites de draw calls.
6. Exportar GLB, testar importação no Godot 4.8 e gerar LODs/versões de textura para Android.
7. Validar licença comercial de cada malha, textura, animação e fonte antes de incorporar.

## Auditoria de licença
- GDQuest 3D Characters: código MIT; arte CC-BY-NC-SA 4.0. Não usar os modelos num produto comercial.
- Smitner-Studio tentacle-arm-showcase: MIT. Usado como referência técnica; o código 2D não foi incorporado.
- Configura: candidato a framework modular, não integrado.
- Nenhum modelo externo binário foi importado nesta revisão. A ponte GitHub usada aqui não baixa arquivos binários de repositórios; não declarar que modelos GLB/FBX foram baixados.
