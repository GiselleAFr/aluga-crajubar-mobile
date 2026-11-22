import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInput;

import 'components/register_header.dart';
import 'components/register_text_field.dart';
import 'components/remember_me.dart';
import 'components/register_button.dart';
import 'components/return_login.dart';
import 'register_success_page.dart';
import '../../services/auth_service.dart';
import '../../responsive_content.dart';
import '../../utils/input_formatters.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nomeController = TextEditingController();
  final emailController = TextEditingController();
  final telefoneController = TextEditingController();
  final senhaController = TextEditingController();
  final confirmarSenhaController = TextEditingController();

  final nomeFocus = FocusNode();
  final emailFocus = FocusNode();
  final telefoneFocus = FocusNode();
  final senhaFocus = FocusNode();
  final confirmarFocus = FocusNode();

  bool lembrarMe = true;
  bool mostrarSenha = false;
  bool mostrarConfirmarSenha = false;
  bool cadastrando = false;
  final authService = AuthService();

  @override
  void dispose() {
    nomeController.dispose();
    emailController.dispose();
    telefoneController.dispose();
    senhaController.dispose();
    confirmarSenhaController.dispose();
    nomeFocus.dispose();
    emailFocus.dispose();
    telefoneFocus.dispose();
    senhaFocus.dispose();
    confirmarFocus.dispose();
    super.dispose();
  }

  void _erro(String mensagem, FocusNode foco) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), behavior: SnackBarBehavior.floating),
    );
    foco.requestFocus();
  }

  Future<void> cadastrar() async {
    if (cadastrando) return;

    final nome = nomeController.text.trim();
    final email = emailController.text.trim();
    final digitos = telefoneController.text.replaceAll(RegExp(r'\D'), '');
    final senha = senhaController.text;

    if (nome.isEmpty) return _erro('Informe seu nome.', nomeFocus);
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return _erro('Informe um e-mail válido.', emailFocus);
    }
    if (digitos.length != 10 && digitos.length != 11) {
      return _erro('Informe um telefone válido, com DDD.', telefoneFocus);
    }
    if (senha.length < 8) {
      return _erro('A senha deve ter no mínimo 8 caracteres.', senhaFocus);
    }
    if (senha != confirmarSenhaController.text) {
      return _erro('As senhas não coincidem.', confirmarFocus);
    }

    setState(() => cadastrando = true);
    try {
      final user = await authService.register(
        name: nome,
        email: email,
        phone: '+55$digitos',
        password: senha,
        passwordConfirmation: confirmarSenhaController.text,
        remember: lembrarMe,
      );
      if (!mounted) return;

      // Permite que o navegador ofereça salvar a senha.
      TextInput.finishAutofillContext();

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => RegisterSuccessPage(user: user)),
        (_) => false,
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.fieldErrors.values.firstOrNull ?? error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível concluir o cadastro. Tente novamente.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => cadastrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContent(
            maxWidth: 560,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: AutofillGroup(
              child: Column(
                children: [
                  const SizedBox(height: 45),
                  const RegisterHeader(),
                  const SizedBox(height: 36),

                  // NOME
                  RegisterTextField(
                    hint: 'Nome',
                    icon: Icons.person_outline,
                    controller: nomeController,
                    focusNode: nomeFocus,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    onSubmitted: (_) => emailFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),

                  // E-MAIL
                  RegisterTextField(
                    hint: 'E-mail',
                    icon: Icons.email_outlined,
                    controller: emailController,
                    focusNode: emailFocus,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    onSubmitted: (_) => telefoneFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),

                  // TELEFONE (máscara (88) 99999-9999)
                  RegisterTextField(
                    hint: 'Telefone',
                    icon: Icons.phone_outlined,
                    controller: telefoneController,
                    focusNode: telefoneFocus,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    inputFormatters: const [
                      DigitsMaskInputFormatter(
                        maxDigits: 11,
                        formatDigits: formatBrazilianPhoneDigits,
                      ),
                    ],
                    onSubmitted: (_) => senhaFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),

                  // SENHA
                  RegisterTextField(
                    hint: 'Senha',
                    icon: Icons.lock_outline,
                    controller: senhaController,
                    focusNode: senhaFocus,
                    senha: true,
                    mostrarSenha: mostrarSenha,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    onSubmitted: (_) => confirmarFocus.requestFocus(),
                    onToggleSenha: () =>
                        setState(() => mostrarSenha = !mostrarSenha),
                  ),
                  const SizedBox(height: 12),

                  // CONFIRMAR SENHA: Enter cadastra
                  RegisterTextField(
                    hint: 'Confirmar Senha',
                    icon: Icons.lock_outline,
                    controller: confirmarSenhaController,
                    focusNode: confirmarFocus,
                    senha: true,
                    mostrarSenha: mostrarConfirmarSenha,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    onSubmitted: (_) => cadastrar(),
                    onToggleSenha: () => setState(
                      () => mostrarConfirmarSenha = !mostrarConfirmarSenha,
                    ),
                  ),
                  const SizedBox(height: 5),

                  RememberMe(
                    value: lembrarMe,
                    onChanged: (valor) =>
                        setState(() => lembrarMe = valor ?? false),
                  ),
                  const SizedBox(height: 40),

                  RegisterButton(
                    onPressed: cadastrando ? null : cadastrar,
                    isLoading: cadastrando,
                  ),
                  const SizedBox(height: 20),

                  ReturnLogin(onPressed: () => Navigator.pop(context)),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}