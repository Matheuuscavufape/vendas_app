# Gerenciamento de estado compartilhado

Atividade individual de Desenvolvimento de Aplicações Mobile, a partir do
[Vendas App — atividade-04](https://github.com/alexlsilva7/vendas_app/tree/atividade-04).

O `SettingsViewModel` estende `ChangeNotifier` e mantém o tema em memória.
Uma única instância é disponibilizada pelo Provider acima do `MaterialApp`.
O menu lateral utiliza `SwitchListTile` para alterar essa mesma preferência,
e `notifyListeners()` atualiza o aplicativo com os temas de `UiConfig`.
O estado permanece ativo durante a navegação.

A persistência utiliza [Shared Preferences](https://pub.dev/packages/shared_preferences),
conforme a documentação da biblioteca. A chave `isDarkMode` armazena um `bool`:
`true` para escuro e `false` para claro. O `SettingsService` salva com `setBool`
e recupera com `getBool`. A leitura acontece antes de `runApp`; quando a chave
não existe, o aplicativo inicia no modo claro. Clientes, produtos, categorias
e pedidos continuam armazenados no Couchbase Lite.

## Executar no Windows

Use uma pasta sem acentos no caminho para evitar falhas na compilação Windows.

```powershell
cd atividade-estado-compartilhado
flutter pub get
flutter run -d windows
```

## Validação

```powershell
flutter test
```

Os testes verificam o tema inicial, a recuperação da preferência, a notificação
dos widgets, a persistência dos dois modos e o compartilhamento da mesma
instância entre o menu e as telas durante a navegação.

Para validar manualmente, abra o menu lateral, alterne o tema, navegue até
Clientes, retorne e confira o controle. Feche e abra o aplicativo para verificar
a recuperação da escolha salva.
