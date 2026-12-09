import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/colors.dart';
import '../../core/utils/screening_ui_helpers.dart';
import '../../models/screening_model.dart';
import '../../providers/screening_provider.dart';
import '../screening/new_screening_screen.dart';
import '../screening/screening_results_screen.dart';

class PatientPortfolioScreen extends StatefulWidget {
  final String patientKey;
  final String initialPatientName;

  const PatientPortfolioScreen({
    super.key,
    required this.patientKey,
    required this.initialPatientName,
  });

  @override
  State<PatientPortfolioScreen> createState() => _PatientPortfolioScreenState();
}

class _PatientPortfolioScreenState extends State<PatientPortfolioScreen> {
  String _selectedRiskFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final portfolio = context.watch<ScreeningProvider>().getPortfolioByKey(widget.patientKey);
    final displayName = portfolio?.name ?? widget.initialPatientName;

    if (portfolio == null || portfolio.screenings.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(displayName),
          centerTitle: true,
          backgroundColor: AppColors.primary,
          elevation: 0,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'No screening records found for this patient.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    // All screenings in this portfolio are strictly ordered Newest -> Oldest
    final allPatientScreenings = portfolio.screenings;
    final filteredScreenings = _selectedRiskFilter == 'All'
        ? allPatientScreenings
        : allPatientScreenings
            .where((s) => s.riskLevel.toLowerCase() == _selectedRiskFilter.toLowerCase())
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              displayName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Text(
              'Patient Portfolio',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: Colors.white70),
            ),
          ],
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'New Screening',
            icon: const Icon(Icons.add_a_photo_outlined, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NewScreeningScreen(
                    existingPatient: portfolio.toExistingPatient(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildPortfolioHeader(context, portfolio),
                  const SizedBox(height: 20),

                  // Timeline Header + Sort Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Screening Timeline (${filteredScreenings.length})',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.grey.shade800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.arrow_downward_rounded, size: 14, color: AppColors.primary),
                            SizedBox(width: 4),
                            Text(
                              'New to Old',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Portfolio Risk Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All', allPatientScreenings.length),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'High',
                          portfolio.countByRisk('High'),
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Medium',
                          portfolio.countByRisk('Medium'),
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Low',
                          portfolio.countByRisk('Low'),
                          color: AppColors.success,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (filteredScreenings.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'No "$_selectedRiskFilter" risk screenings recorded for this patient.',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ...filteredScreenings.map((item) {
                      final originalIndex = allPatientScreenings.indexOf(item);
                      final scanNumber = portfolio.totalScreenings - originalIndex;
                      final isLatest = originalIndex == 0;
                      return _buildTimelineScreeningCard(
                        context,
                        item,
                        scanNumber: scanNumber,
                        isLatest: isLatest,
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioHeader(BuildContext context, PatientPortfolio portfolio) {
    final latestRiskColor = ScreeningUiHelpers.getRiskColor(portfolio.latestRiskLevel);
    final initial = portfolio.name.trim().isNotEmpty ? portfolio.name.trim()[0].toUpperCase() : 'P';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      portfolio.name,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${portfolio.age} yrs • ${portfolio.gender}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: latestRiskColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: latestRiskColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  portfolio.latestRiskLevel,
                  style: TextStyle(
                    color: latestRiskColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoBadge(Icons.smoking_rooms_outlined, 'Smoking: ${portfolio.smokingHabit}'),
              _buildInfoBadge(Icons.local_bar_outlined, 'Alcohol: ${portfolio.drinkingHabit}'),
              _buildInfoBadge(
                Icons.calendar_today_outlined,
                'Latest: ${ScreeningUiHelpers.formatShortDate(portfolio.latestScreeningDate)}',
              ),
              _buildInfoBadge(
                Icons.folder_copy_outlined,
                '${portfolio.totalScreenings} Total Scan${portfolio.totalScreenings > 1 ? 's' : ''}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NewScreeningScreen(
                      existingPatient: portfolio.toExistingPatient(),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add_a_photo_outlined, size: 18, color: Colors.white),
              label: const Text(
                'Add New Screening',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int count, {Color? color}) {
    final isSelected = _selectedRiskFilter == label;
    final chipColor = color ?? AppColors.primary;

    return FilterChip(
      label: Text(
        '$label ($count)',
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.grey.shade800,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
      ),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedRiskFilter = label),
      selectedColor: chipColor,
      backgroundColor: Colors.white,
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: isSelected ? chipColor : Colors.grey.shade300),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    );
  }

  Widget _buildTimelineScreeningCard(
    BuildContext context,
    ScreeningModel item, {
    required int scanNumber,
    required bool isLatest,
  }) {
    final riskColor = ScreeningUiHelpers.getRiskColor(item.riskLevel);
    final dateTimeStr = ScreeningUiHelpers.formatDateTime(item.date);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isLatest
            ? BorderSide(color: AppColors.primary.withValues(alpha: 0.35), width: 1.5)
            : BorderSide.none,
      ),
      elevation: isLatest ? 3 : 1.5,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ScreeningResultsScreen(result: item)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScreeningUiHelpers.buildThumbnail(item.imagePath, size: 68),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Row: Scan Number + Latest pill + Risk Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Screening #$scanNumber',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (isLatest)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'LATEST',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: riskColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: riskColor.withValues(alpha: 0.4)),
                          ),
                          child: Text(
                            item.riskLevel,
                            style: TextStyle(
                              color: riskColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Date & Time + Confidence
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 2,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time_rounded, size: 13, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              dateTimeStr,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        if (item.confidence > 0)
                          Text(
                            '• ${item.confidence.toStringAsFixed(1)}% AI Conf.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    if (item.patientDetails.symptoms.trim().isNotEmpty) ...[
                      Text(
                        'Symptoms: ${item.patientDetails.symptoms.trim()}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                    ],

                    Text(
                      item.conditionDetails,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(top: 22.0),
                child: Icon(Icons.chevron_right, color: AppColors.primary, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
