import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/supabase_client.dart';

class RegistrationFormState {
  final Map<String, dynamic> formData;

  RegistrationFormState({this.formData = const {}});

  RegistrationFormState copyWith({Map<String, dynamic>? formData}) {
    return RegistrationFormState(
      formData: formData ?? this.formData,
    );
  }
}

class RegistrationFormNotifier extends StateNotifier<RegistrationFormState> {
  RegistrationFormNotifier() : super(RegistrationFormState());

  void updateFormData(Map<String, dynamic> newData) {
    state = state.copyWith(
      formData: {...state.formData, ...newData},
    );
  }

  Future<bool> isEmailTaken(String email) async {
    try {
      final response = await AppSupabaseClient.supabase
          .from('users')
          .select('email')
          .eq('email', email)
          .single();
      return response.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}

final registrationFormProvider =
    StateNotifierProvider<RegistrationFormNotifier, RegistrationFormState>(
        (ref) {
  return RegistrationFormNotifier();
});
