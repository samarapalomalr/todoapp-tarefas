<h1 align="center">✅ TodoApp Tarefas</h1>

<p align="center">
  <b>App de tarefas em Flutter com calendário, metas, painel de progresso e uma IA que estima a chance de você concluir cada tarefa.</b><br/>
  Tudo offline, salvo no próprio aparelho.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white"/>
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white"/>
  <img src="https://img.shields.io/badge/SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white"/>
  <img src="https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white"/>
  <img src="https://img.shields.io/badge/Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black"/>
</p>

<p align="center">
  <img src="docs/demo.gif" alt="Demonstração do TodoApp" width="270"/>
</p>

---

## ✨ Funcionalidades

**📅 Hoje**
- Calendário em português (semana ou mês) com marcadores nos dias que têm tarefas (verdes quando o dia foi 100% concluído)
- Anel de progresso do dia, saudação ("Bom dia, Samara") e lista ordenada: importantes primeiro, concluídas no fim
- **Deslize para a direita** para concluir e **para a esquerda** para apagar, com **Desfazer**
- Tarefas com **notas**, marcação de **importante** e data (Hoje, Amanhã ou qualquer dia)
- Num dia passado com pendências, um botão leva tudo para hoje

**🎯 Metas**: objetivos sem data ("Terminar o TCC"), com barra de progresso.

**📊 Progresso**
- 🔥 Sequência de dias seguidos concluindo tarefas
- Taxa de conclusão, total de tarefas concluídas e metas alcançadas
- Gráfico dos últimos 7 dias e o seu dia da semana mais produtivo

**🤖 IA de previsão de conclusão**
- Um classificador **Naive Bayes** treinado **no próprio celular** com o seu histórico (palavras do título, importância e dia da semana)
- Ao digitar uma tarefa nova, o app mostra a chance estimada de você concluí-la ("72% de chance")
- Mostra quais palavras você costuma concluir e quais costumam ficar para depois
- A acurácia é medida de forma honesta: treina com os 80% mais antigos e testa nos 20% mais recentes

**🌙 Revisão do dia**: a partir das 20h aparece uma vez por dia com o resumo, uma mensagem e a opção de levar as pendentes para amanhã.

**🔐 Conta e privacidade**
- Senhas com **hash SHA-256 + salt** e 10 mil iterações (nunca em texto puro)
- O app lembra do login ao ser reaberto
- Tema **claro, escuro ou do sistema**

## 🏗️ Arquitetura

```
lib/
├── main.dart                     # inicialização, tema, idioma e troca login ↔ app
├── core/                         # tema, datas em pt-BR e hash de senha
├── data/database_helper.dart     # SQLite v2 (com migração automática da v1)
├── models/task.dart
├── providers/                    # sessão (AuthProvider) e tema (SettingsProvider)
├── services/
│   ├── completion_predictor.dart # IA Naive Bayes (Dart puro)
│   └── stats_service.dart        # sequência, taxa, últimos 7 dias
├── pages/                        # login, cadastro, Hoje, Metas, Progresso, folhas
└── widgets/                      # item de tarefa, anel de progresso, cards
```

- **Banco v2**: tarefas e metas na mesma tabela, índices, chaves estrangeiras e operações por `id`. Na v1, a lista inteira do dia era apagada e regravada a cada clique. Quem usava a v1 tem os dados e as senhas migrados automaticamente.
- **Estado** com Provider. A tela muda sozinha entre login e app conforme a sessão.

## 🚀 Como rodar

```bash
flutter pub get
flutter run            # no celular conectado (Android) ou no Linux
flutter test           # testes de IA, estatísticas, modelo e senha
```

**No celular Android pelo cabo:** ative as *Opções do desenvolvedor* (toque 7 vezes em "Número da versão"), ligue a **Depuração USB**, conecte o cabo, aceite o aviso no celular e rode `flutter devices` para confirmar que ele aparece.

**Gerar o APK:** `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`

## 🧪 Testes

`test/` cobre a IA (tokenização, aprendizado, acurácia), as estatísticas (sequência, últimos 7 dias, melhor dia), o modelo de tarefa e o hash de senha.
