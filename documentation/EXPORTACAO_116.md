# Exportação e distribuição — 1.0.0 Demo

Projeto-fonte consolidado, sem EXE compilado neste ZIP. Use Godot 4.7.2 stable e templates correspondentes, já utilizados na homologação anterior.

## Método gráfico
1. Extraia em nova pasta; faça backup dos dados locais usando Projeto > Abrir pasta de dados do usuário. Importe project.godot.
2. Editor > Gerenciar modelos de exportação: instale os modelos da mesma versão. Projeto > Exportar: Windows x64 - Demo, **sem depuração**, caminho build/Windows_Demo/Dawn_Yokai_Mysteries.exe. Para QA, Windows x64 - Teste interno, com depuração, caminho build/Windows_QA/Dawn_Yokai_Mysteries_QA.exe.
3. Confira EXE, PCK e DLLs, ícone, propriedades Windows (1.0.0.0), menu (1.0.0 • Demo ou Teste interno). Execute fora do editor.
4. Copie os cinco TXT de distribution/ e COPYRIGHT.txt oficial do motor exato renomeado GODOT_COPYRIGHT.txt. Finalize os créditos e licenças antes de gerar o manifesto. Não distribua os relatórios, fontes ou dados locais.
5. Para manifesto SHA256SUMS.txt e ZIP candidato, prefira o script abaixo. Se usar método gráfico, gere o manifesto com hashes de todos os arquivos (exceto o próprio manifesto), formato hash, dois espaços, caminho relativo com barras /. Teste o pacote extraído em outra pasta.

## Método automatizado
No PowerShell na raiz do projeto (ajuste caminhos, sem alterar políticas de segurança):
```
.\tools\windows\Exportar-Windows.ps1 -Godot 'C:\Godot\Godot_v4.7.2-stable_win64_console.exe' -Modo Demo -GodotCopyright 'C:\Godot\COPYRIGHT.txt'
```
Para QA, troque -Modo Demo por -Modo QA. O script gera pasta única, logs, EXE/PCK, documentação, manifesto e ZIP _1.0.0_CANDIDATO. O nome candidato é intencional. Não publica nada. Execute o verificador (Python 3.8+):
```
python tools/windows/verificar_distribuicao.py "build/Windows_Demo_<identificador>" --modo Demo --saida "build/verificacao_100.json"
```
O verificador não comprova autoria, segurança, execução, nem versão interna; confira também os metadados e os testes. Se editar documentos ou arquivos após gerar o manifesto, gere novo manifesto e novo ZIP e verifique de novo. Nenhum arquivo de QA deve ir para a distribuição pública.

## Portão de publicação
Preencha ACEITACAO_116.md e REGISTRO_PUBLICACAO_100.md com evidências. Não renomeie o candidato como pacote oficial de distribuição até confirmar os direitos, o copyright oficial, os créditos finais, a integridade do ZIP extraído e o teste final. Se algum critério essencial falhar, mantenha para teste local. Compatibilidade ampla não homologada deve ser explicitada. Assinatura digital opcional, atualmente ausente.

Referências: https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_windows.html e https://docs.godotengine.org/en/4.7/about/complying_with_licenses.html.
