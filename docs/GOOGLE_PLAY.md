# Publicação na Google Play

## Pré-requisitos
- Conta de desenvolvedor Google Play (~$25 taxa única)
- APK/AAB assinado com keystore de release
- Supabase configurado em produção

## Passo a passo

### 1. Preparar o app para release

Em `app/pubspec.yaml`, atualize a versão:
```yaml
version: 1.0.0+1   # nome+código
```
O código (número após +) deve ser incrementado a cada upload.

### 2. Gerar AAB assinado
```bash
cd app
flutter build appbundle --release
```
Saída: `build/app/outputs/bundle/release/app-release.aab`

### 3. Google Play Console
1. Acesse [play.google.com/console](https://play.google.com/console)
2. **Create app** → preencha nome, idioma, tipo (app), gratuito/pago
3. Complete a ficha do app:
   - Descrição curta e longa em português
   - Screenshots (mínimo 2 por dispositivo)
   - Ícone 512×512px
   - Política de privacidade (obrigatório)
4. **Releases → Production → Create release**
5. Faça upload do `.aab`
6. Preencha as notas da versão
7. Revise e envie para revisão

### 4. Política de Privacidade (obrigatório)
Por tratar dados de saúde, crie uma política de privacidade clara.
Hospede em URL pública (ex: GitHub Pages) e informe no Console.

### 5. Declarações necessárias
- **Permissões sensíveis**: justifique o uso de localização (SOS)
- **Dados de saúde**: declare no formulário de segurança de dados
- **Público-alvo**: adultos (familiar/cuidador) + idosos

## Checklist de release
- [ ] `version` incrementado no `pubspec.yaml`
- [ ] URL e anon key do Supabase de produção em `main.dart`
- [ ] `flutter build appbundle --release` executado com sucesso
- [ ] Screenshots em pt-BR adicionados
- [ ] Política de privacidade publicada
- [ ] Formulário de segurança de dados preenchido
