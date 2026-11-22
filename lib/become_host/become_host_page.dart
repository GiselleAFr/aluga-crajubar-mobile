import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../responsive_content.dart';
import '../services/auth_service.dart';
import '../services/landlord_service.dart';
import '../shared/flow_header.dart';
import '../utils/input_formatters.dart';
import '../utils/form_scroll.dart';
import 'components/form_section.dart';
import 'components/host_document_field.dart';
import 'components/labeled_form_field.dart';

/// Cadastro para virar locador.
///
/// As fotos do documento são exigidas para enviar o cadastro, mas, neste MVP,
/// não são enviadas ao servidor (não há análise de administrador).
class BecomeHostPage extends StatefulWidget {
  const BecomeHostPage({super.key, required this.user, required this.onSubmit});

  final AuthUser user;

  /// Envia o cadastro. Deve lançar [LandlordApiException] em caso de erro.
  final Future<void> Function(HostRegistration form) onSubmit;

  @override
  State<BecomeHostPage> createState() => _BecomeHostPageState();
}

class _BecomeHostPageState extends State<BecomeHostPage> {
  static const _maxDocumentBytes = 10 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _docsKey = GlobalKey();
  late final TextEditingController _nameController;
  late final TextEditingController _cpfController;
  late final TextEditingController _birthDateController;
  late final TextEditingController _emailController;
  late final TextEditingController _primaryPhoneController;
  late final TextEditingController _secondaryPhoneController;
  late final TextEditingController _commercialPhoneController;

  HostDocumentType _documentType = HostDocumentType.rg;
  PickedPhoto? _front;
  PickedPhoto? _back;
  bool _documentError = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    final nationalPhone = (user.phone ?? '')
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^55(?=\d{10,11}$)'), '');

    _nameController = TextEditingController(text: user.name);
    _cpfController = TextEditingController();
    _birthDateController = TextEditingController();
    // O e-mail vem da conta e não pode ser alterado aqui.
    _emailController = TextEditingController(text: user.email);
    _primaryPhoneController = TextEditingController(
      text: formatBrazilianPhoneDigits(nationalPhone),
    );
    _secondaryPhoneController = TextEditingController();
    _commercialPhoneController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cpfController.dispose();
    _birthDateController.dispose();
    _emailController.dispose();
    _primaryPhoneController.dispose();
    _secondaryPhoneController.dispose();
    _commercialPhoneController.dispose();
    super.dispose();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Campo obrigatório' : null;

  String? _validateCpf(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length != 11) return 'Informe um CPF com 11 dígitos';
    if (RegExp(r'^(\d)\1{10}$').hasMatch(digits)) return 'Informe um CPF válido';

    int digitAt(int end) {
      var sum = 0;
      for (var i = 0; i < end; i++) {
        sum += int.parse(digits[i]) * (end + 1 - i);
      }
      final rest = sum % 11;
      return rest < 2 ? 0 : 11 - rest;
    }

    if (digitAt(9) != int.parse(digits[9]) ||
        digitAt(10) != int.parse(digits[10])) {
      return 'Informe um CPF válido';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    return digits.length == 10 || digits.length == 11
        ? null
        : 'Informe um telefone válido com DDD';
  }

  String? _validateOptionalPhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;
    return _validatePhone(value);
  }

  DateTime? _parseBirthDate(String text) {
    final parts = text.split('/');
    if (parts.length != 3 ||
        parts[0].length != 2 ||
        parts[1].length != 2 ||
        parts[2].length != 4) {
      return null;
    }
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;

    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) return null;
    return date;
  }

  String? _validateBirthDate(String? value) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;

    final date = _parseBirthDate(value!);
    if (date == null || date.isAfter(DateTime.now())) {
      return 'Informe uma data válida';
    }
    return null;
  }

  Future<void> _selectBirthDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (selected == null || !mounted) return;

    setState(() {
      _birthDateController.text =
          '${selected.day.toString().padLeft(2, '0')}/'
          '${selected.month.toString().padLeft(2, '0')}/'
          '${selected.year}';
    });
  }

  Future<PickedPhoto?> _pickDocument() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Imagens', extensions: ['jpg', 'jpeg', 'png']),
        ],
      );
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      if (bytes.lengthInBytes > _maxDocumentBytes) {
        if (mounted) _message('Escolha uma imagem de até 10 MB.');
        return null;
      }
      return PickedPhoto(name: file.name, bytes: bytes);
    } catch (_) {
      if (mounted) _message('Não foi possível abrir a imagem selecionada.');
      return null;
    }
  }

  Future<void> _pickFront() async {
    final photo = await _pickDocument();
    if (photo != null && mounted) setState(() => _front = photo);
  }

  Future<void> _pickBack() async {
    final photo = await _pickDocument();
    if (photo != null && mounted) setState(() => _back = photo);
  }

  Future<void> _submit() async {
    if (_sending) return;

    final formOk = _formKey.currentState!.validate();
    final documentsOk = _front != null && _back != null;
    setState(() => _documentError = !documentsOk);

    if (!formOk || !documentsOk) {
      final personalInvalid =
          _required(_nameController.text) != null ||
          _validateCpf(_cpfController.text) != null ||
          _validateBirthDate(_birthDateController.text) != null;

      // Leva a pessoa até o que precisa corrigir, no centro da tela.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (personalInvalid || documentsOk) {
          scrollToFirstFormError(_formKey);
        } else if (_docsKey.currentContext != null) {
          Scrollable.ensureVisible(
            _docsKey.currentContext!,
            alignment: 0.1,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
          );
        }
      });

      _message(
        !documentsOk
            ? 'Envie a foto da frente e do verso do documento.'
            : 'Corrija os campos destacados em vermelho.',
      );
      return;
    }

    final form = HostRegistration(
      fullName: _nameController.text.trim(),
      cpf: _cpfController.text.replaceAll(RegExp(r'\D'), ''),
      birthDate: _parseBirthDate(_birthDateController.text)!,
      documentType: _documentType,
      email: _emailController.text.trim(),
      primaryPhone: _primaryPhoneController.text.trim(),
      secondaryPhone: _secondaryPhoneController.text.trim(),
      commercialPhone: _commercialPhoneController.text.trim(),
    );

    setState(() => _sending = true);
    try {
      await widget.onSubmit(form);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on LandlordApiException catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      _message(error.fieldErrors.values.firstOrNull ?? error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      _message('Não foi possível enviar o cadastro. Tente novamente.');
    }
  }

  Widget _documentTypeButton(HostDocumentType type) {
    final selected = _documentType == type;
    const vinho = Color(0xFFA83232);

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? vinho : Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => setState(() => _documentType = type),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: selected ? vinho : vinho.withValues(alpha: 0.3),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                type.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF666666),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const vinho = Color(0xFFA83232);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const FlowHeader(
              titulo: 'Tornar-se locador',
              subtitulo: 'Cadastre-se para anunciar seus imóveis',
            ),
            Expanded(
              child: SingleChildScrollView(
                child: ResponsiveContent(
                  maxWidth: 560,
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: vinho,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.home_work_outlined, color: Colors.white, size: 30),
                              SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'Alugue seus imóveis por diária ou por mês e '
                                  'acompanhe as solicitações de reserva pelo app.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    height: 1.4,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        FormSection(
                          title: 'Dados Pessoais',
                          children: [
                            LabeledTextFormField(
                              label: 'Nome Completo',
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              validator: _required,
                            ),
                            LabeledTextFormField(
                              label: 'CPF',
                              controller: _cpfController,
                              keyboardType: TextInputType.number,
                              hintText: '123.456.789-00',
                              inputFormatters: const [
                                DigitsMaskInputFormatter(
                                  maxDigits: 11,
                                  formatDigits: formatCpfDigits,
                                ),
                              ],
                              validator: _validateCpf,
                            ),
                            LabeledTextFormField(
                              label: 'Data de Nascimento',
                              controller: _birthDateController,
                              hintText: 'dd/mm/aaaa',
                              keyboardType: TextInputType.number,
                              inputFormatters: const [
                                DigitsMaskInputFormatter(
                                  maxDigits: 8,
                                  formatDigits: formatDateDigits,
                                ),
                              ],
                              validator: _validateBirthDate,
                              suffix: IconButton(
                                onPressed: _selectBirthDate,
                                icon: const Icon(
                                  Icons.calendar_today_outlined,
                                  color: vinho,
                                  size: 18,
                                ),
                                tooltip: 'Selecionar data',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        SizedBox(key: _docsKey, height: 0),
                        FormSection(
                          title: 'Documento de Identidade',
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tipo de Documento',
                                  style: TextStyle(
                                    color: Color(0xFF1A1A1A),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    _documentTypeButton(HostDocumentType.rg),
                                    const SizedBox(width: 8),
                                    _documentTypeButton(HostDocumentType.cnh),
                                    const SizedBox(width: 8),
                                    _documentTypeButton(HostDocumentType.passport),
                                  ],
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                HostDocumentField(
                                  label: 'Foto do documento (frente)',
                                  file: _front,
                                  hasError: _documentError,
                                  onPick: _pickFront,
                                  onRemove: () => setState(() => _front = null),
                                ),
                                const SizedBox(height: 12),
                                HostDocumentField(
                                  label: 'Foto do documento (verso)',
                                  file: _back,
                                  hasError: _documentError,
                                  onPick: _pickBack,
                                  onRemove: () => setState(() => _back = null),
                                ),
                              ],
                            ),
                            const Text(
                              'A foto deve estar legível e sem cortes.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF666666), fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        FormSection(
                          title: 'Dados de Contato',
                          children: [
                            LabeledTextFormField(
                              label: 'E-mail da conta',
                              controller: _emailController,
                              enabled: false,
                            ),
                            LabeledTextFormField(
                              label: 'Telefone Principal',
                              controller: _primaryPhoneController,
                              keyboardType: TextInputType.phone,
                              hintText: '(88) 99999-9999',
                              inputFormatters: const [
                                DigitsMaskInputFormatter(
                                  maxDigits: 11,
                                  formatDigits: formatBrazilianPhoneDigits,
                                ),
                              ],
                              validator: _validatePhone,
                            ),
                            LabeledTextFormField(
                              label: 'Telefone Secundário (Opcional)',
                              controller: _secondaryPhoneController,
                              keyboardType: TextInputType.phone,
                              hintText: '(00) 00000-0000',
                              inputFormatters: const [
                                DigitsMaskInputFormatter(
                                  maxDigits: 11,
                                  formatDigits: formatBrazilianPhoneDigits,
                                ),
                              ],
                              validator: _validateOptionalPhone,
                            ),
                            LabeledTextFormField(
                              label: 'Telefone Comercial (Opcional)',
                              controller: _commercialPhoneController,
                              keyboardType: TextInputType.phone,
                              hintText: '(00) 0000-0000',
                              inputFormatters: const [
                                DigitsMaskInputFormatter(
                                  maxDigits: 11,
                                  formatDigits: formatBrazilianPhoneDigits,
                                ),
                              ],
                              validator: _validateOptionalPhone,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _sending ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: vinho,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                            ),
                            child: _sending
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Enviar Cadastro de Locador',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Ao enviar, você poderá cadastrar seus imóveis na hora.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF666666), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}