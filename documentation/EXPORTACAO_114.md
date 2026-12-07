# Etapa 11.4 — exportação Windows x64 (0.11.3)

Base 0.11.2 aprovada com ressalva de estabilidade prolongada. O projeto-fonte foi preparado para dois perfis. **Não há executável neste ZIP**: Godot e templates não estavam instalados no ambiente de preparação. Compilação, exportação e execução precisam ser confirmadas localmente. A demo não está liberada para publicação.

## Método recomendado: editor Godot 4.7.2 stable (standard)

1. Extraia todo o projeto em uma nova pasta e faça backup de `user://` usando Projeto > Abrir pasta de dados do usuário. Não altere os dados existentes; ambas as edições usam o mesmo diretório e esquema.
2. Importe `project.godot` na mesma Godot 4.7.2 stable usada nos testes anteriores. Aguarde a importação de todos os recursos.
3. No menu Editor > Gerenciar modelos de exportação (Manage Export Templates), instale os modelos oficiais correspondentes exatamente à versão. Não misture versões. Se houver aviso de ferramenta de edição de recursos/ícones, siga a documentação oficial e verifique os metadados do executável.
4. Projeto > Exportar. Selecione **Windows x64 - Demo**. Clique em Exportar projeto. Desmarque **Exportar com depuração** (Export With Debug). Caminho: `build/Windows_Demo/Dawn_Yokai_Mysteries.exe`. A pasta já existe no ZIP; crie-a caso tenha sido removida.
5. Para o teste interno, selecione **Windows x64 - Teste interno**, marque Exportar com depuração e use `build/Windows_QA/Dawn_Yokai_Mysteries_QA.exe`. Este inclui os laboratórios e a coleta de desempenho; não distribua ao público. O perfil público bloqueia ferramentas técnicas mesmo se exportado incorretamente em debug, mas ainda assim use release.
6. Confira o EXE e o PCK de mesmo nome, eventuais DLLs e outros arquivos gerados. Execute diretamente pelo Explorador, sem iniciar pelo editor. Verifique Propriedades > Detalhes (versão 0.11.3.0, nome do produto e ícone). Caso a exportação reporte erros, corrija-os antes de avançar.
7. Copie `distribution/LEIA-ME.txt`, `CREDITOS.txt`, `LICENCAS.txt` e o `COPYRIGHT.txt` oficial da versão exata do motor (renomeado `GODOT_COPYRIGHT.txt`) para a pasta de saída. Revise direitos autorais do jogo antes de publicar. Não copie código-fonte ou pastas de diagnóstico pessoais. Compacte apenas o conteúdo da pasta de saída em um ZIP de teste.

## Alternativa automatizada (PowerShell no Windows)

Em um PowerShell aberto na raiz do projeto, se a política local permitir a execução de scripts:

```powershell
.\tools\windows\Exportar-Windows.ps1 -Godot 'C:\Godot\Godot_v4.7.2-stable_win64_console.exe' -Modo Demo
.\tools\windows\Exportar-Windows.ps1 -Godot 'C:\Godot\Godot_v4.7.2-stable_win64_console.exe' -Modo QA
```

Ajuste o caminho para o seu editor (não um template). Opcionalmente, adicione `-GodotCopyright 'C:\caminho\COPYRIGHT.txt'`, apontando para o arquivo oficial correspondente. O script cria uma pasta única em `build`, verifica versão do editor, importa, exporta, verifica códigos de saída/logs, cabeçalho PE x64, cabeçalho PCK e metadados do EXE, copia documentação, calcula SHA-256 e gera um ZIP candidato. Sem o copyright oficial, o candidato é apenas para testes locais. Não altera política de execução do Windows. Caso não possa executar scripts, use o método gráfico acima. O script não foi executado neste ambiente (PowerShell e Godot indisponíveis).

## Decisões técnicas

- Forward+ preservado; Windows x86_64, PCK separado, sem assinatura digital nesta etapa. Mantenha EXE e PCK juntos. O PCK separado facilita inspeção e eventual assinatura digital futura. Não desative o SmartScreen/antivírus para testar. Requisitos mínimos e assinatura ainda pendentes.
- Identidade: ícone ICO multirresolução gerado do `icon.svg` existente; sem alterar a arte original. Metadados de produto configurados; empresa é descrição provisória do projeto independente, não uma atribuição de titularidade. Créditos provisórios.
- Exclusões explícitas dos laboratórios de personagens e cena técnica no perfil público, mais documentação/ferramentas de desenvolvimento. `summer_preview.tscn` e o script correspondente são compartilhados com `opening_story.tscn` e precisam permanecer no pacote. `preview_music_097.wav` e `preview_sfx_097.wav` são necessários para Configurações > Áudio. Não excluir por nome genérico `preview` ou `prototype`.
- A feature `dawn_public` desativa menu, atalhos e coleta; o roteador permite apenas as seis cenas de jogo quando ferramentas técnicas não estão habilitadas. O autoload do diagnóstico permanece como dependência inativa em release. Isso não é proteção contra engenharia reversa.
- O perfil inclui JSONs de narrativa acessados por FileAccess e o arquivo `docs/house_layout.json`, indispensável à construção da grade de navegação. Não excluir a pasta `docs` por inteiro. Nome do projeto, caminhos de `user://`, save schema, preferências, gameplay, modelos e caches foram mantidos.
- Shader baker desativado nesta etapa para manter a configuração conhecida; nenhuma promessa de requisitos mínimos de hardware, redução de FPS ou ganho de performance.

## Referências oficiais

- https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html
- https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_windows.html
- https://docs.godotengine.org/en/4.7/classes/class_editorexportplatformwindows.html
- https://docs.godotengine.org/en/4.7/about/complying_with_licenses.html
