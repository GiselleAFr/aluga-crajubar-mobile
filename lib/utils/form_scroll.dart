import 'package:flutter/material.dart';

/// Rola a tela até o primeiro campo com erro dentro do formulário.
///
/// Use depois de `validate()` falhar. Chame dentro de
/// `WidgetsBinding.instance.addPostFrameCallback`, para que as mensagens de
/// erro já estejam na tela.
void scrollToFirstFormError(GlobalKey<FormState> formKey) {
  final formContext = formKey.currentContext;
  if (formContext is! Element) return;

  FormFieldState<dynamic>? first;

  void visit(Element element) {
    if (first != null) return;
    if (element is StatefulElement) {
      final state = element.state;
      if (state is FormFieldState && state.hasError) {
        first = state;
        return;
      }
    }
    element.visitChildren(visit);
  }

  formContext.visitChildElements(visit);

  final target = first;
  if (target == null) return;

  Scrollable.ensureVisible(
    target.context,
    alignment: 0.35,
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOut,
  );
}