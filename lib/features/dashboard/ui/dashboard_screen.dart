import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/api/describe_error.dart';
import '../../../core/navigation/nav_item.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_metric_card.dart';
import '../data/dashboard_models.dart';
import '../data/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final session = ref.watch(sessionProvider);
    final async = ref.watch(dashboardProvider);

    return RefreshIndicator(
      color: c.brand,
      onRefresh: () async => ref.invalidate(dashboardProvider),
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          _greeting(c, session),
          const SizedBox(height: AppSpacing.xl),
          async.when(
            loading: () => _loading(c),
            error: (e, _) => _error(context, ref, c, describeError(e)),
            data: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (data.loadError != null) ...[
                  _loadErrorBanner(c, data.loadError!,
                      onRetry: () => ref.invalidate(dashboardProvider)),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _content(context, c, session, data),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Some figures failed to load (not just "nothing yet"): say why, in the
  /// backend's words, and offer a retry. The affected cards show "—".
  Widget _loadErrorBanner(AppColors c, String message,
      {required VoidCallback onRetry}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.dangerSubtle,
        borderRadius: const BorderRadius.all(AppRadius.mdR),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: c.danger),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Some figures couldn\'t be loaded: $message',
              style: AppTypography.body.copyWith(color: c.danger),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }

  // ---- Greeting -----------------------------------------------------------
  Widget _greeting(AppColors c, Session? session) {
    final name = session?.fullName.split(' ').first ?? '';
    final org = session?.organizationName ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name.isEmpty ? 'Welcome back' : 'Welcome back, $name',
          style: AppTypography.display.copyWith(color: c.textPrimary),
        ),
        if (org.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(org, style: AppTypography.body.copyWith(color: c.textSecondary)),
        ],
      ],
    );
  }

  // ---- Loading ------------------------------------------------------------
  Widget _loading(AppColors c) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.huge),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(color: c.brand),
            const SizedBox(height: AppSpacing.lg),
            Text('Loading your dashboard…',
                style: AppTypography.body.copyWith(color: c.textSecondary)),
          ],
        ),
      ),
    );
  }

  // ---- Error --------------------------------------------------------------
  Widget _error(BuildContext context, WidgetRef ref, AppColors c, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Center(
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: c.dangerSubtle,
                  borderRadius: const BorderRadius.all(AppRadius.lgR),
                ),
                child: Icon(Icons.cloud_off_rounded, color: c.danger, size: 26),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Couldn\'t load the dashboard',
                  style: AppTypography.subtitle.copyWith(color: c.textPrimary)),
              const SizedBox(height: AppSpacing.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(color: c.textSecondary),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton.primary(
                label: 'Try again',
                icon: Icons.refresh_rounded,
                onPressed: () => ref.invalidate(dashboardProvider),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- Content ------------------------------------------------------------
  Widget _content(
      BuildContext context, AppColors c, Session? session, DashboardData d) {
    final role = session?.role ?? AppRole.teachingStaff;
    final cards = _metricsFor(role, c, d);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final perRow = constraints.maxWidth > 900
                ? 4
                : constraints.maxWidth > 560
                ? 2
                : 1;
            final spacing = AppSpacing.lg;
            final cardWidth =
                (constraints.maxWidth - spacing * (perRow - 1)) / perRow;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final card in cards)
                  SizedBox(width: cardWidth, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        _supportingSection(context, c, role, d),
      ],
    );
  }

  List<Widget> _metricsFor(AppRole role, AppColors c, DashboardData d) {
    String n(int? v) => v == null ? '—' : NumberFormat.decimalPattern().format(v);
    String cedis(double? v) =>
        v == null ? '—' : '₵${NumberFormat('#,##0.00').format(v)}';

    switch (role) {
      case AppRole.principal:
        return [
          AppMetricCard(icon: Icons.groups_rounded, label: 'Students', value: n(d.totalStudents)),
          _staffCard(c, d),
          _feesCard(c, d),
          AppMetricCard(icon: Icons.receipt_long_rounded, label: 'Total Expenses', value: cedis(d.totalExpenses), accent: c.warning),
        ];
      case AppRole.administrator:
        return [
          AppMetricCard(icon: Icons.groups_rounded, label: 'Students', value: n(d.totalStudents)),
          AppMetricCard(icon: Icons.badge_rounded, label: 'Staff', value: n(d.totalStaff), accent: c.info),
          AppMetricCard(icon: Icons.school_rounded, label: 'Teaching Staff', value: n(d.totalTeachingStaff), accent: c.brand400),
        ];
      case AppRole.accountant:
        return [
          AppMetricCard(icon: Icons.account_balance_wallet_rounded, label: 'Total Fees', value: cedis(d.totalFees)),
          AppMetricCard(icon: Icons.payments_rounded, label: 'Fees Collected', value: cedis(d.feesPaid), accent: c.success),
          AppMetricCard(icon: Icons.receipt_long_rounded, label: 'Total Expenses', value: cedis(d.totalExpenses), accent: c.warning),
        ];
      case AppRole.teachingStaff:
        return [
          AppMetricCard(icon: Icons.groups_rounded, label: d.className.toString(), value: n(d.totalClassStudents)),
        ];
    }
  }

  /// Card shell matching AppMetricCard (icon plate + label header) with a
  /// custom value area.
  Widget _dashCardShell(
      AppColors c, {
        required IconData icon,
        required Color iconColor,
        required String label,
        required Widget child,
      }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: c.border, width: AppStroke.hairline),
        boxShadow: [
          BoxShadow(color: c.shadow, blurRadius: 12, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconColor,
                  borderRadius: const BorderRadius.all(Radius.circular(9)),
                ),
                child: Icon(icon, size: 18, color: c.onBrand),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(label,
                    style:
                    AppTypography.bodyStrong.copyWith(color: c.textPrimary),
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }

  /// Staff card: teaching staff as the headline, total staff beneath.
  Widget _staffCard(AppColors c, DashboardData d) {
    String n(int? v) =>
        v == null ? '—' : NumberFormat.decimalPattern().format(v);
    return _dashCardShell(
      c,
      icon: Icons.school_rounded,
      iconColor: c.info,
      label: 'Teaching Staff',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(n(d.totalTeachingStaff),
              style: AppTypography.metric.copyWith(color: c.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Text('${n(d.totalStaff)} total staff',
              style: AppTypography.caption.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }

  /// Fees card: amount collected, of the term total, with a % progress bar.
  Widget _feesCard(AppColors c, DashboardData d) {
    String cedis(double? v) =>
        v == null ? '—' : '₵${NumberFormat('#,##0.00').format(v)}';
    final total = d.totalFees ?? 0.0;
    final paid = d.feesPaid ?? 0.0;
    final ratio = (total > 0 ? paid / total : 0.0).clamp(0.0, 1.0).toDouble();
    final pct = (ratio * 100).round();
    return _dashCardShell(
      c,
      icon: Icons.payments_rounded,
      iconColor: c.success,
      label: 'Fees',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(cedis(d.feesPaid),
              style: AppTypography.metric.copyWith(color: c.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Text('collected of ${cedis(d.totalFees)}',
              style: AppTypography.caption.copyWith(color: c.textSecondary)),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(999)),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: c.border,
              valueColor: AlwaysStoppedAnimation<Color>(c.success),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('$pct% collected',
              style: AppTypography.caption.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }

  Widget _supportingSection(
      BuildContext context, AppColors c, AppRole role, DashboardData d) {
    switch (role) {
      case AppRole.accountant:
        return _listCard(
          c,
          title: 'Recent transactions',
          empty: 'No recent transactions.',
          rows: d.recentTransactions
              .map((t) => _RowData(t.studentName, t.amount, t.date))
              .toList(),
          leadingIcon: Icons.receipt_rounded,
        );
      case AppRole.principal:
        final absent = _listCard(
          c,
          title: 'Absent today',
          empty: 'No absentees recorded today.',
          rows: d.absentStudents
              .map((s) => _RowData(s.studentName, s.className, ''))
              .toList(),
          leadingIcon: Icons.event_busy_rounded,
        );
        final fees = _classFeesCard(c, d);
        // Side by side on wide windows, stacked otherwise.
        return LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth > 900
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: fees),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(flex: 2, child: absent),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    fees,
                    const SizedBox(height: AppSpacing.lg),
                    absent,
                  ],
                ),
        );
      case AppRole.administrator:
        return _listCard(
          c,
          title: 'Recent activity',
          empty: 'No recent activity.',
          rows: d.recentLogs
              .map((l) => _RowData(l.action, l.createdBy, l.date))
              .toList(),
          leadingIcon: Icons.history_rounded,
        );
      case AppRole.teachingStaff:
        return _guidanceCard(c);
    }
  }

  /// Principal: fees per class for the current term, with a collection bar.
  Widget _classFeesCard(AppColors c, DashboardData d) {
    final money = NumberFormat('#,##0.00');
    String cedis(double v) => '₵${money.format(v)}';
    final head = AppTypography.label.copyWith(color: c.textSecondary);
    final cell = AppTypography.body.copyWith(color: c.textPrimary);

    Widget figure(String text, TextStyle style, int flex) => Expanded(
          flex: flex,
          child: Text(text,
              textAlign: TextAlign.right,
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        );

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: AppSectionHeader(title: 'Fees by class · this term'),
          ),
          Divider(height: 1, color: c.divider),
          if (d.classFees.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Center(
                child: Text(
                  d.classFeesNote ?? 'No class fees set for this term yet.',
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(color: c.textMuted),
                ),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(flex: 4, child: Text('Class', style: head)),
                  figure('Students', head, 2),
                  figure('Expected', head, 3),
                  figure('Paid', head, 3),
                  figure('Outstanding', head, 3),
                ],
              ),
            ),
            for (final f in d.classFees)
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.className.isEmpty ? '—' : f.className,
                              style: AppTypography.bodyStrong
                                  .copyWith(color: c.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: AppSpacing.xs),
                          Tooltip(
                            message:
                                '${(f.collectedRatio * 100).round()}% collected',
                            child: ClipRRect(
                              borderRadius:
                                  const BorderRadius.all(Radius.circular(999)),
                              child: LinearProgressIndicator(
                                value: f.collectedRatio,
                                minHeight: 4,
                                backgroundColor: c.border,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(c.success),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    figure(NumberFormat.decimalPattern().format(f.students), cell, 2),
                    figure(cedis(f.expected), cell, 3),
                    figure(cedis(f.paid), cell, 3),
                    figure(
                      cedis(f.outstanding),
                      cell.copyWith(
                          color: f.outstanding > 0 ? c.danger : c.success),
                      3,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }

  Widget _guidanceCard(AppColors c) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.checklist_rounded, color: c.textSecondary, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your day',
                    style:
                    AppTypography.label.copyWith(color: c.textSecondary)),
                const SizedBox(height: AppSpacing.xs),
                Text(
                    'view attendance, record conduct, and enter results for '
                        'your class from the sidebar.',
                    style: AppTypography.body.copyWith(color: c.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _listCard(
      AppColors c, {
        required String title,
        required String empty,
        required List<_RowData> rows,
        required IconData leadingIcon,
      }) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppSectionHeader(title: title),
          ),
          Divider(height: 1, color: c.divider),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Center(
                child: Text(empty,
                    style: AppTypography.body.copyWith(color: c.textMuted)),
              ),
            )
          else
            ...rows.take(8).map((r) => _row(c, r, leadingIcon)),
        ],
      ),
    );
  }

  Widget _row(AppColors c, _RowData r, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: c.brand50,
              borderRadius: const BorderRadius.all(AppRadius.mdR),
            ),
            child: Icon(icon, size: 16, color: c.brand),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.primary.isEmpty ? '—' : r.primary,
                  style: AppTypography.bodyStrong.copyWith(color: c.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (r.secondary.isNotEmpty)
                  Text(
                    r.secondary,
                    style: AppTypography.caption.copyWith(color: c.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (r.trailing.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.md),
            Text(
              r.trailing,
              style: AppTypography.caption.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _RowData {
  final String primary;
  final String secondary;
  final String trailing;
  const _RowData(this.primary, this.secondary, this.trailing);
}
