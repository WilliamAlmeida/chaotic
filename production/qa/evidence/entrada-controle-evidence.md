# Evidência: Entrada com controle Xbox real (story jogo-e-fluxo/002)

**Status**: PENDENTE (playtest manual; sem controle disponível na implementação)

Marcar cada item com a data e o resultado.

- [ ] Eventos de controle em "All Devices" funcionam no 4.7.2/SDL3 (todos os botões do mapa Rede disparam as ações `rede_*`)
- [ ] Conferir no editor 4.7.2 que cada evento de teclado/mouse/controle está em "All Devices" (o arquivo grava `device:-1`)
- [ ] LT+RT dispara `expl_escanear` só com `expl_mirar` segurada (regra no consumidor; vale quando o Explorador existir)
- [ ] Desconectar o controle emite `controle_desconectado` nos contextos REDE/EXPLORACAO (`Input.joy_connection_changed` com SDL3)
- [ ] Analógico esquerdo/direito: zona morta e `camera_*` (analógico direito) respondem
