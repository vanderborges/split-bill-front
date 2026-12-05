import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/api_error.dart';
import '../../../shared/validators.dart';
import '../../../shared/widgets/keyboard_done_bar.dart';
import '../services/auth_repository.dart';

/// "Esqueci a senha": pede o e-mail e, depois, o código recebido com a nova
/// senha.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  /// O servidor ignora um novo pedido antes disso.
  static const _resendSeconds = 60;

  final formKey = GlobalKey<FormState>();
  late final emailController = TextEditingController(text: widget.initialEmail);
  final codeController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  bool codeStep = false;
  bool codeRequested = false;
  bool loading = false;
  bool showPassword = false;
  int resendIn = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    emailController.dispose();
    codeController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !loading) {
          _back();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: formKey,
                  child: AutofillGroup(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: codeStep ? _codeFields() : _emailFields(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _emailFields() {
    return [
      _title('Esqueci a senha'),
      const SizedBox(height: 6),
      const Text('Informe o e-mail da sua conta para receber um código.'),
      const SizedBox(height: 24),
      _emailField(onSubmitted: _sendCode),
      const SizedBox(height: 20),
      _primaryButton('Enviar código', _sendCode),
      const SizedBox(height: 8),
      TextButton(
        onPressed: loading ? null : _alreadyHaveCode,
        child: const Text('Já tenho um código'),
      ),
      TextButton(
        onPressed: loading ? null : _back,
        child: const Text('Voltar para entrar'),
      ),
    ];
  }

  List<Widget> _codeFields() {
    return [
      _title('Nova senha'),
      const SizedBox(height: 6),
      Text(codeRequested
          ? 'Se houver uma conta com o e-mail abaixo, o código chega em instantes. Ele vale por 15 minutos.'
          : 'Informe o código que você recebeu por e-mail.'),
      if (codeRequested) ...[
        const SizedBox(height: 12),
        _SpamHint(),
      ],
      const SizedBox(height: 24),
      _emailField(readOnly: true),
      const SizedBox(height: 12),
      KeyboardDoneBar(
        child: TextFormField(
          key: const ValueKey('reset-code'),
          controller: codeController,
          autofillHints: const [AutofillHints.oneTimeCode],
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Código'),
          validator: (value) =>
              (value ?? '').length == 6 ? null : 'O código tem 6 números',
        ),
      ),
      const SizedBox(height: 12),
      _passwordField(
        controller: passwordController,
        label: 'Nova senha',
        action: TextInputAction.next,
        validator: (value) =>
            (value ?? '').length < 6 ? 'Use ao menos 6 caracteres' : null,
      ),
      const SizedBox(height: 12),
      _passwordField(
        controller: confirmController,
        label: 'Confirmar senha',
        action: TextInputAction.done,
        validator: (value) =>
            value != passwordController.text ? 'As senhas não conferem' : null,
        onSubmitted: _save,
      ),
      const SizedBox(height: 20),
      _primaryButton('Salvar nova senha', _save),
      const SizedBox(height: 8),
      TextButton(
        onPressed: loading || resendIn > 0 ? null : _sendCode,
        child: Text(resendIn > 0
            ? 'Reenviar código em ${resendIn}s'
            : 'Reenviar código'),
      ),
      TextButton(
        onPressed: loading ? null : _back,
        child: const Text('Usar outro e-mail'),
      ),
    ];
  }

  Widget _title(String text) =>
      Text(text, style: Theme.of(context).textTheme.headlineMedium);

  Widget _emailField({bool readOnly = false, VoidCallback? onSubmitted}) {
    return TextFormField(
      key: const ValueKey('reset-email'),
      controller: emailController,
      readOnly: readOnly,
      autofillHints: const [AutofillHints.username, AutofillHints.email],
      autocorrect: false,
      maxLength: 120,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      decoration: const InputDecoration(counterText: '', labelText: 'E-mail'),
      validator: (value) =>
          isValidEmail(value ?? '') ? null : 'E-mail inválido',
      onFieldSubmitted: (_) => onSubmitted?.call(),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required TextInputAction action,
    required FormFieldValidator<String> validator,
    VoidCallback? onSubmitted,
  }) {
    return TextFormField(
      controller: controller,
      autofillHints: const [AutofillHints.newPassword],
      maxLength: 64,
      obscureText: !showPassword,
      textInputAction: action,
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        suffixIcon: IconButton(
          tooltip: showPassword ? 'Ocultar senha' : 'Mostrar senha',
          icon: Icon(showPassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined),
          onPressed: () => setState(() => showPassword = !showPassword),
        ),
      ),
      validator: validator,
      onFieldSubmitted: (_) => onSubmitted?.call(),
    );
  }

  Widget _primaryButton(String label, VoidCallback onPressed) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    );
  }

  void _back() {
    if (!codeStep) {
      context.go('/login');
      return;
    }
    _timer?.cancel();
    setState(() {
      codeStep = false;
      codeRequested = false;
      resendIn = 0;
      codeController.clear();
      passwordController.clear();
      confirmController.clear();
    });
  }

  void _alreadyHaveCode() {
    if (formKey.currentState?.validate() == true) {
      setState(() => codeStep = true);
    }
  }

  Future<void> _sendCode() async {
    // No reenvio só o e-mail importa (código e senha ainda vazios).
    if (loading || (!codeStep && formKey.currentState?.validate() != true)) {
      return;
    }
    final resending = codeStep;
    setState(() => loading = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .requestPasswordReset(emailController.text.trim());
      if (!mounted) {
        return;
      }
      setState(() {
        codeStep = true;
        codeRequested = true;
        codeController.clear();
      });
      _startResendTimer();
      if (resending) {
        _message('Pedido enviado. Confira o seu e-mail.');
      }
    } catch (error) {
      _message(friendlyApiError(error));
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => resendIn = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => resendIn--);
      if (resendIn <= 0) {
        timer.cancel();
      }
    });
  }

  Future<void> _save() async {
    if (loading || formKey.currentState?.validate() != true) {
      return;
    }
    setState(() => loading = true);
    try {
      await ref.read(authRepositoryProvider).resetForgottenPassword(
            email: emailController.text.trim(),
            code: codeController.text,
            newPassword: passwordController.text,
          );
      // O celular oferece atualizar a senha salva.
      TextInput.finishAutofillContext();
      if (!mounted) {
        return;
      }
      _message('Senha alterada. Entre com a nova senha.');
      context.go('/login');
    } catch (error) {
      _message(friendlyApiError(error));
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }
}

/// Aviso de que o e-mail do código pode cair fora da caixa de entrada.
class _SpamHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.mark_email_unread_outlined,
              size: 20, color: scheme.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Não chegou? Procure o e-mail "Seu código do DividiAí" nas '
              'pastas Spam, Lixo eletrônico, Promoções ou Atualizações. Se '
              'estiver lá, marque como "Não é spam" para os próximos chegarem '
              'na caixa de entrada.',
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
