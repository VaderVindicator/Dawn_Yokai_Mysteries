# Consolidação 0.9.1 — Etapa 9.9
Scripts e cenas da abertura integrada preservados byte a byte. Consulte documentation/ACEITACAO_099.md.

# Abertura integrada — 0.9.0
`opening_story.tscn` instancia `summer_preview.tscn` com `story_mode = true`. Ambos usam os mesmos 12 planos e o mesmo WAV. Somente o modo história abre o quarto e registra `opening_resolved` e `opening_skipped` após troca bem-sucedida; o laboratório não altera a sessão. Esc confirma o skip, cancelamento restaura a reprodução anterior. Espaço pausa e continua, som pode ser desligado. A preparação dos últimos cenários é antecipada no modo história. A tela final e o quarto compartilham a cor da transição. Os objetivos e diálogos da residência permanecem independentes.

# Laboratório da abertura — 0.8.9
`summer_preview.tscn`: parque original; `summer_preview.gd`: relógio de 66 s; `summer_montage.gd`, `romantic_montage.gd` e `nightmare_montage.gd`: planos 01–09 preservados; `wakeup_montage.gd`: planos 10–12, quarto original em instância isolada, pose de pijama, luz, botão animado e alcance analítico. `wakeup_montage_089.wav`: 50 s originais e 16 s de ambientação sintetizada. Regenerar áudio com `python docs/tools/generate_wakeup_audio_089.py`. Nenhuma alteração em GameState. A integração com a entrada de Makoto fica para 9.8.
