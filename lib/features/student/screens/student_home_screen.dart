import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_view.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/catalog_provider.dart';
import '../widgets/cafeteria_card.dart';
import '../widgets/debug_seed_menu.dart';

class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final cafeterias = ref.watch(cafeteriasProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appName),
        actions: const [DebugSeedMenu()],
      ),
      body: AsyncView(
        value: cafeterias,
        onRetry: () => ref.invalidate(cafeteriasProvider),
        isEmpty: (list) => list.isEmpty,
        emptyIcon: Icons.storefront_outlined,
        emptyTitle: 'No cafeterias yet',
        emptyMessage:
            'In a debug build, open the menu in the corner and seed demo data.',
        data: (list) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(cafeteriasProvider);
              await ref.read(cafeteriasProvider.future);
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              itemCount: list.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${greetingFor(DateTime.now())}, ${user?.firstName ?? 'there'}',
                          style: text.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Pick a cafeteria. The badge follows live orders.',
                          style: text.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final cafeteria = list[index - 1];
                return CafeteriaCard(
                  cafeteria: cafeteria,
                  index: index - 1,
                  onTap: () => context.push(AppRoutes.cafeteriaMenu(cafeteria.id)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
