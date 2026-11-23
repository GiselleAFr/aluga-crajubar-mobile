# Aluga Crajubar — App Flutter

Aplicativo Flutter do **Aluga Crajubar**, um app de aluguel por temporada em Crato, Juazeiro do Norte e Barbalha. O app é a interface do projeto. Os dados vêm da API Laravel do repositório [`GiselleAFr/aluga-crajubar`](https://github.com/GiselleAFr/aluga-crajubar).

Projeto integrador de DevOps — UniFAP.

---

## O que o app faz

- **Conta:** cadastro, login com "lembrar-me", recuperação e alteração de senha, perfil.
- **Cliente:** busca de imóveis com filtros, detalhes com fotos e mapa, favoritos, solicitação de reserva e histórico de hospedagens.
- **Locador:** cadastro de imóveis (dados, endereço, localização no mapa e até 10 fotos), lista dos próprios imóveis e solicitações de reserva para confirmar ou recusar.
- **Notificações:** gravadas na API e consultadas pelo app a cada 20 segundos.

---

## Como rodar

### 1. Subir a API (back-end)

O app **não funciona sozinho**: ele precisa da API rodando.

O link do GitHub é só o código-fonte, não um servidor. Siga o README do repositório [`aluga-crajubar`](https://github.com/GiselleAFr/aluga-crajubar). Com Docker, o resumo é:

```powershell
# na pasta do back-end
docker compose up -d
curl.exe -i http://localhost/up   # deve responder HTTP 200
```

A API fica atrás do **Traefik, na porta 80**, sem `:8000`. Não é preciso rodar `php artisan serve`.

### 2. Rodar o app

Requisito: Flutter SDK instalado (`flutter doctor` sem erros para a plataforma que você vai usar).

```powershell
flutter pub get

# Chrome
flutter run -d chrome

# Emulador Android (com o emulador já aberto)
flutter run
```

### 3. Entrar com uma conta de demonstração

O seed da API cria sempre as mesmas contas. A senha de todas é `password`:

| Perfil | E-mail |
|--------|--------|
| Cliente | `cliente@alugacrajubar.test` |
| Locador | `proprietario@alugacrajubar.test` |
| Admin | `admin@alugacrajubar.test` |

Também existem `cliente1@` e `cliente2@`, e `proprietario1@` e `proprietario2@`, todos com `@alugacrajubar.test`. Os 10 imóveis de demonstração já vêm com fotos.

---

## URL da API

A URL base é definida em `apiBaseUrl`, no arquivo `lib/services/auth_service.dart`. O padrão escolhe sozinho pela plataforma:

| Onde o app roda | URL padrão | Observação |
|-----------------|------------|------------|
| Chrome / desktop | `http://localhost/api` | O app roda no próprio PC |
| Emulador Android | `http://10.0.2.2/api` | `10.0.2.2` é o "localhost do PC" visto de dentro do emulador |
| Celular físico | *(informar manualmente)* | Use o IP do PC na mesma rede Wi-Fi |

Para usar outra URL sem mexer no código, passe `--dart-define`:

```powershell
# celular físico na mesma rede (troque pelo IP do seu PC: ipconfig → "Endereço IPv4")
flutter run --dart-define=API_BASE_URL=http://192.168.0.10/api

# API rodando sem Docker (php artisan serve)
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
```

> No celular, `localhost` aponta para o **próprio celular**, e não para o PC. Por isso é preciso usar o IP.
>
> Depois de trocar a URL, faça um **restart completo**: tecla `R` ou rodar o `flutter run` de novo. O hot reload (`r`) não recarrega constantes.

### Fotos dos imóveis

A API monta os links das fotos com o `APP_URL` dela, por exemplo `http://localhost/storage/imoveis/1/casa01.jpg`. O `lib/utils/media_url.dart` troca o `localhost` desses links pelo host da URL da API. Por isso as fotos também carregam no emulador e no celular.

No **Chrome**, o app usa a estratégia de imagem por elemento HTML (`webHtmlElementStrategy`). Assim as fotos de outra origem carregam sem precisar de CORS.

### HTTP sem HTTPS

Em desenvolvimento a API roda em HTTP:
- **Android debug:** liberado.
- **Android release:** precisa de HTTPS ou de liberar tráfego HTTP (`usesCleartextTraffic`).
- **iOS:** exige HTTPS (ATS).

Em produção, use sempre uma URL `https://`.

---

## Estrutura

```
lib/
├── main.dart
├── services/        # chamadas à API (auth, imóveis, reservas, favoritos, locador, notificações)
├── login/           # login, cadastro e recuperação de senha
├── home/            # tela inicial, cards e grade de imóveis
├── search/          # busca com filtros
├── properties/      # detalhes do imóvel
├── favorites/       # favoritos
├── reservation/     # solicitação, lista e detalhes de reservas
├── landlord/        # área do locador: imóveis, fotos, localização, solicitações
├── become_host/     # pedido para virar locador
├── notifications/   # central e preferências de notificação
├── profile/         # perfil e histórico
├── security/        # alteração de senha
├── help/            # FAQ
├── shared/          # componentes reutilizados
└── utils/           # formatadores, media_url, links externos
```

O token Bearer é guardado no armazenamento seguro do dispositivo (`flutter_secure_storage`). As rotas consumidas estão documentadas no README da API.

### Testes

```powershell
flutter test
```

---

## Problemas comuns

| Sintoma | Causa provável | Solução |
|---------|----------------|---------|
| "Não foi possível se conectar à API" | API fora do ar ou URL errada (com `:8000` antigo) | Conferir `docker compose ps` no back, testar `http://localhost/up` e revisar a URL da tabela acima |
| Erro mencionando `127.0.0.1:5433` | O app chamou o `php artisan serve` antigo | Desligar o `artisan serve` e usar a URL do Traefik (sem porta) |
| Funciona no Chrome, mas não no celular | Uso de `localhost` no celular | Usar `--dart-define=API_BASE_URL=http://IP-DO-PC/api`, com PC e celular na mesma rede |
| Imagens não aparecem | API sem fotos, ou URL da API diferente do `APP_URL` | Rodar o seed da API de novo e conferir a URL |
| Mudei a URL e nada mudou | Hot reload não recarrega constantes | Restart completo (`R`) ou `flutter run` de novo |