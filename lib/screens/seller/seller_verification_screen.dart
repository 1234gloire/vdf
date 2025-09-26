import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';

class SellerVerificationScreen extends StatelessWidget {
  const SellerVerificationScreen({super.key, required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final status = user.sellerVerificationStatus;
    final userStatus = user.status;
    final colorScheme = Theme.of(context).colorScheme;

    IconData icon;
    Color iconColor;
    String title;
    String message;

    if (userStatus == UserStatus.suspended) {
      icon = Icons.report_problem_outlined;
      iconColor = colorScheme.error;
      title = 'Compte suspendu';
      message = user.rejectionReason?.isNotEmpty == true
          ? 'Votre compte a été suspendu. Motif: ${user.rejectionReason}.'
          : 'Votre compte a été suspendu. Veuillez contacter le support.';
    } else {
      switch (status) {
        case SellerVerificationStatus.pending:
          icon = Icons.hourglass_empty_outlined;
          iconColor = Colors.orange;
          title = 'Validation en attente';
          message =
              'Merci pour votre inscription en tant que vendeur. Votre dossier est en cours d\'examen. Vous recevrez une notification une fois la validation effectuée.';
          break;
        case SellerVerificationStatus.underReview:
          icon = Icons.rate_review_outlined;
          iconColor = Colors.blue;
          title = 'Dossier en révision';
          message =
              'Votre dossier fait l\'objet d\'une révision supplémentaire. Nous vous informerons bientôt du résultat.';
          break;
        case SellerVerificationStatus.rejected:
          icon = Icons.cancel_outlined;
          iconColor = colorScheme.error;
          title = 'Demande rejetée';
          message = user.rejectionReason?.isNotEmpty == true
              ? 'Votre demande de validation a été rejetée. Motif: ${user.rejectionReason}. Vous pouvez contacter le support pour plus de détails.'
              :
              'Votre demande de validation a été rejetée. Veuillez contacter le support pour plus d\'informations.';
          break;
        case SellerVerificationStatus.approved:
          icon = Icons.verified_outlined;
          iconColor = Colors.green;
          title = 'Compte validé';
          message =
              'Votre compte vendeur est validé. Si vous voyez cet écran, veuillez actualiser les informations.';
          break;
        case SellerVerificationStatus.notApplicable:
          icon = Icons.info_outline;
          iconColor = colorScheme.primary;
          title = 'Statut indisponible';
          message =
              'Nous ne trouvons pas votre statut de vendeur. Veuillez contacter le support si le problème persiste.';
          break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vérification vendeur'),
        actions: [
          IconButton(
            onPressed: () => context.read<AuthProvider>().signOut(),
            icon: const Icon(Icons.logout),
            tooltip: 'Se déconnecter',
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: iconColor.withValues(alpha: 0.12),
                  child: Icon(icon, color: iconColor, size: 48),
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
                if (user.verificationNotes != null && user.verificationNotes!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notes de l\'équipe',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(user.verificationNotes!),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => context.read<AuthProvider>().refreshUser(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Actualiser le statut'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.read<AuthProvider>().signOut(),
                      icon: const Icon(Icons.logout),
                      label: const Text('Se déconnecter'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
