import 'package:flutter/material.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/service/api_client.dart';
import 'package:mobile/service/auth_storage_service.dart';
import 'package:mobile/service/user/user_service.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/screen_header.dart';
import 'package:mobile/widgets/graffiti/grain.dart';
import 'package:mobile/widgets/motion/vibester_shake.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';

/// Confirmação de e-mail por código ao criar a conta (segue para a edição de
/// perfil). A redefinição de senha tem tela própria, com o código do
/// `/auth/password/forgot` — `ResetPasswordScreen`.
///
/// Duas correções vieram com o redesenho: o código tem 6 dígitos, mas a
/// validação local liberava com 5 (`length < 5`) e o erro só aparecia depois
/// da ida ao servidor; e o erro exibido era o `toString()` da exceção crua num
/// SnackBar. Agora a caixa de código treme quando o código é rejeitado —
/// resposta imediata, no lugar onde o erro aconteceu.
///
/// As seis caixas dividem por igual a largura do conteúdo.
class EmailConfirmScreen extends StatefulWidget {
  final String email;
  final String senha;

  const EmailConfirmScreen({
    required this.email,
    required this.senha,
    super.key,
  });

  @override
  State<EmailConfirmScreen> createState() => _EmailConfirmScreenState();
}

class _EmailConfirmScreenState extends State<EmailConfirmScreen> {
  static const _codeLength = 6;

  bool _pinError = false;
  int _errorTick = 0;
  bool _isLoading = false;
  final _pinController = TextEditingController();
  final _userService = UserService();

  Future<void> _aoVerificar() async {
    try {
      final loginResponse = await _userService.login(
        emailOuUsername: widget.email,
        password: widget.senha,
      );

      final token = loginResponse['accessToken'];
      final refreshToken = loginResponse['refreshToken'] as String?;
      final accountId = loginResponse['accountId'];

      ApiClient.setSession(accessToken: token, refreshToken: refreshToken);

      // Mesmo tratamento da tela de login: a conta já foi criada e o token é
      // válido, então falha ao carregar o perfil não desfaz o cadastro.
      UserModel usuarioLogado;
      try {
        final profileResponse = await _userService.getProfile(accountId);
        usuarioLogado = UserModel.fromProfileJson(
          profileResponse,
          accountId: accountId,
          token: token,
        );
      } catch (e) {
        debugPrint('Cadastro OK, mas falhou ao carregar o perfil: $e');
        usuarioLogado = UserModel.fromLoginJson(loginResponse);
      }

      await AuthStorageService.saveTokens(
        accessToken: token,
        refreshToken: refreshToken,
      );

      await AuthStorageService.saveSession(usuarioLogado);

      // Primeira etapa do cadastro, gravada antes de navegar: a partir daqui
      // a pilha é descartada a cada passo, então esta marca é a única coisa
      // que sabe onde o usuário parou se o app for fechado.
      await AuthStorageService.marcarEtapa(EtapaCadastro.perfil);

      if (!mounted) return;
      context.read<UserProvider>().setUser(usuarioLogado);

      // A conta existe e a sessão está salva: register e email-confirm não
      // podem continuar alcançáveis pelo voltar. Antes ficavam na pilha, e o
      // usuário já logado caminhava de volta para a tela de criar conta.
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.profileEditing,
        (route) => false,
      );
    } catch (e) {
      debugPrint(e.toString());
      ApiClient.clearSession();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('E-mail confirmado. Agora entra com a sua senha.'),
        ),
      );
      // Fallback de erro: descarta register e email-confirm, deixando
      // apenas a tela inicial abaixo do login.
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
        ModalRoute.withName(AppRoutes.initialScreen),
      );
    }
  }

  Future<void> _verificarCodigo() async {
    if (_pinController.text.length < _codeLength) {
      setState(() {
        _pinError = true;
        _errorTick++;
      });
      return;
    }

    setState(() {
      _pinError = false;
      _isLoading = true;
    });

    try {
      await _userService.verifyEmail(
        email: widget.email,
        code: _pinController.text,
      );
      await _aoVerificar();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pinError = true;
        _errorTick++;
      });
      debugPrint('Falha ao verificar código: $e');
      // A mensagem vem do auth-service: "Código inválido" (422) e "Serviço de
      // perfil indisponível" (502) pedem ações diferentes do usuário.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is Exception
                ? e.toString().replaceFirst('Exception: ', '')
                : 'Código errado ou vencido. Confere no seu e-mail.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final defaultTheme = PinTheme(
      height: 58,
      textStyle: context.typography.number.copyWith(
        color: context.colors.textPrimary,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.hairline),
        borderRadius: AppRadius.smAll,
      ),
    );

    final focusedTheme = defaultTheme.copyWith(
      decoration: defaultTheme.decoration!.copyWith(
        border: Border.all(
          color: context.colors.ambar,
          width: AppStroke.regular,
        ),
      ),
    );

    final errorTheme = defaultTheme.copyWith(
      decoration: defaultTheme.decoration!.copyWith(
        border: Border.all(
          color: context.colors.error,
          width: AppStroke.regular,
        ),
      ),
    );

    return Scaffold(
      backgroundColor: context.colors.noturno,
      body: Stack(
        children: [
          const Positioned.fill(child: Grain(opacity: 0.04, density: 0.4)),
          SafeArea(
            // A lista corre até a borda; o respiro do gesto vai no `padding`.
            bottom: false,
            child: ListView(
              padding: EdgeInsets.only(
                bottom: AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                const ScreenHeader(
                  title: 'Confirma\nseu e-mail',
                  bottomSpacing: AppSpacing.md,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screen,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          style: context.typography.bodyLarge.copyWith(
                            color: context.colors.textSecondary,
                          ),
                          children: [
                            const TextSpan(
                              text:
                                  'A gente mandou um código de 6 números pra ',
                            ),
                            TextSpan(
                              text: widget.email,
                              style: TextStyle(
                                color: context.colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const TextSpan(text: '.'),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.xl),

                      // Treme a cada rejeição — inclusive quando é o mesmo
                      // erro de novo, porque o contador muda junto.
                      VibesterShake(
                        trigger: _errorTick,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            const gap = AppSpacing.sm;
                            final width =
                                (constraints.maxWidth -
                                    gap * (_codeLength - 1)) /
                                _codeLength;

                            return Pinput(
                              length: _codeLength,
                              defaultPinTheme: defaultTheme.copyWith(
                                width: width,
                              ),
                              focusedPinTheme: focusedTheme.copyWith(
                                width: width,
                              ),
                              errorPinTheme: errorTheme.copyWith(width: width),
                              cursor: Container(
                                width: AppStroke.regular,
                                height: AppSpacing.xl,
                                color: context.colors.ambar,
                              ),
                              separatorBuilder: (_) =>
                                  const SizedBox(width: gap),
                              controller: _pinController,
                              forceErrorState: _pinError,
                              onChanged: (_) {
                                if (_pinError) {
                                  setState(() => _pinError = false);
                                }
                              },
                              onCompleted: (_) => _verificarCodigo(),
                            );
                          },
                        ),
                      ),

                      if (_pinError)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.md),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: context.colors.error,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Confere o código: são 6 números',
                                  style: context.typography.labelMedium
                                      .copyWith(color: context.colors.error),
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: AppSpacing.xl),
                      VibesterButton(
                        label: 'Confirmar e-mail',
                        state: _isLoading
                            ? VibesterButtonState.loading
                            : VibesterButtonState.idle,
                        onPressed: _verificarCodigo,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
