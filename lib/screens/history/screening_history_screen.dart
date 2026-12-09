import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/colors.dart';
import '../../core/utils/screening_ui_helpers.dart';
import '../../models/screening_model.dart';
import '../../providers/screening_provider.dart';
import '../screening/select_patient_screen.dart';
import 'patient_portfolio_screen.dart';

class ScreeningHistoryScreen extends StatefulWidget {
  const ScreeningHistoryScreen({super.key});

  @override
  State<ScreeningHistoryScreen> createState() => _ScreeningHistoryScreenState();
}

class _ScreeningHistoryScreenState extends State<ScreeningHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedRiskFilter = 'All'; // 'All', 'High', 'Medium', 'Low'
  PatientSortOption _selectedSort = PatientSortOption.newestFirst;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PatientPortfolio> _filterAndSortPortfolios(List<PatientPortfolio> allPortfolios) {
    final filtered = allPortfolios.where((portfolio) {
      // 1. Risk Level Filter (patient has at least one screening with this risk)
      if (_selectedRiskFilter != 'All') {
        if (portfolio.countByRisk(_selectedRiskFilter) == 0) {
          return false;
        }
      }

      // 2. Search Query Filter (Patient Name Folder, Symptoms, Risk, Gender, Date)
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.trim().toLowerCase();

      if (portfolio.name.toLowerCase().contains(q)) return true;

      return portfolio.screenings.any((item) {
        final riskMatch = item.riskLevel.toLowerCase().contains(q);
        final genderMatch = item.patientDetails.gender.toLowerCase().contains(q);
        final symptomsMatch = item.patientDetails.symptoms.toLowerCase().contains(q);
        final dateMatch = item.date.toString().toLowerCase().contains(q) ||
            ScreeningUiHelpers.formatShortDate(item.date).toLowerCase().contains(q);
        return riskMatch || genderMatch || symptomsMatch || dateMatch;
      });
    }).toList();

    return PatientPortfolio.sortPortfolios(filtered, _selectedSort);
  }

  @override
  Widget build(BuildContext context) {
    final allPortfolios = context.watch<ScreeningProvider>().patientPortfolios;
    final filteredPortfolios = _filterAndSortPortfolios(allPortfolios);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Screening History'),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Search & Filter Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Search Field
                  TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search patient folder by name...',
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                      prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.grey, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All', allPortfolios.length),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'High',
                          allPortfolios.where((p) => p.countByRisk('High') > 0).length,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Medium',
                          allPortfolios.where((p) => p.countByRisk('Medium') > 0).length,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Low',
                          allPortfolios.where((p) => p.countByRisk('Low') > 0).length,
                          color: AppColors.success,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Results count & Sort By header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.folder_shared_rounded, size: 18, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Patient Portfolios (${filteredPortfolios.length}/${allPortfolios.length})',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.grey.shade800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ScreeningUiHelpers.buildSortButton<PatientSortOption>(
                    selectedValue: _selectedSort,
                    options: PatientSortOption.values,
                    labelBuilder: (opt) => opt.label,
                    onSelected: (opt) => setState(() => _selectedSort = opt),
                  ),
                ],
              ),
            ),

            // Content List or Empty State
            Expanded(
              child: allPortfolios.isEmpty
                  ? _buildEmptyState()
                  : filteredPortfolios.isEmpty
                      ? _buildNoResultsState()
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredPortfolios.length,
                          itemBuilder: (context, index) {
                            final portfolio = filteredPortfolios[index];
                            return _buildPatientFolderCard(portfolio);
                          },
                        ),
            ),
          ],
        ),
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
          fontSize: 13,
        ),
      ),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _selectedRiskFilter = label;
        });
      },
      selectedColor: chipColor,
      backgroundColor: AppColors.background,
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? chipColor : Colors.grey.shade300,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    );
  }

  Widget _buildPatientFolderCard(PatientPortfolio portfolio) {
    final latestRiskColor = ScreeningUiHelpers.getRiskColor(portfolio.latestRiskLevel);
    final latestDateStr = ScreeningUiHelpers.formatShortDate(portfolio.latestScreeningDate);
    final highCount = portfolio.countByRisk('High');
    final medCount = portfolio.countByRisk('Medium');
    final lowCount = portfolio.countByRisk('Low');

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.14)),
      ),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PatientPortfolioScreen(
              patientKey: portfolio.patientKey,
              initialPatientName: portfolio.name,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Folder Icon Container with Screening Count Badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.folder_rounded,
                      color: AppColors.primary,
                      size: 34,
                    ),
                  ),
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        '${portfolio.totalScreenings}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),

              // Patient Portfolio Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            portfolio.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: latestRiskColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: latestRiskColor.withValues(alpha: 0.4)),
                          ),
                          child: Text(
                            portfolio.latestRiskLevel,
                            style: TextStyle(
                              color: latestRiskColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${portfolio.age} yrs • ${portfolio.gender} • ${portfolio.smokingHabit} smoker',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.folder_open_rounded, size: 13, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              '${portfolio.totalScreenings} Screening${portfolio.totalScreenings > 1 ? 's' : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time, size: 12, color: Colors.grey),
                            const SizedBox(width: 3),
                            Text(
                              'Latest: $latestDateStr',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (portfolio.totalScreenings > 1) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (highCount > 0) _buildMiniCountTag('$highCount High', AppColors.error),
                          if (medCount > 0) _buildMiniCountTag('$medCount Med', AppColors.warning),
                          if (lowCount > 0) _buildMiniCountTag('$lowCount Low', AppColors.success),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: AppColors.primary, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniCountTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.folder_off_outlined, size: 54, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Patient Portfolios Yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'You have not performed any oral cancer screenings yet. Start a screening to create patient folders here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SelectPatientScreen()),
                );
              },
              icon: const Icon(Icons.add_a_photo_outlined, color: Colors.white),
              label: const Text('Start First Screening', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 14),
            Text(
              'No matching patient folders',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
            ),
            const SizedBox(height: 6),
            Text(
              'No patient portfolios match "$_searchQuery" with filter "$_selectedRiskFilter".',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            TextButton.icon(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                  _selectedRiskFilter = 'All';
                });
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reset Filters'),
            ),
          ],
        ),
      ),
    );
  }
}
