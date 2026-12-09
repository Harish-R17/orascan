import 'dart:convert';
import 'package:flutter/material.dart';
import '../colors.dart';

/// Shared UI helpers for screening history and patient portfolio screens.
class ScreeningUiHelpers {
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static Color getRiskColor(String level) {
    switch (level) {
      case 'High':
        return AppColors.error;
      case 'Medium':
        return AppColors.warning;
      case 'Inappropriate Image':
      case 'Invalid Image':
        return Colors.deepOrange;
      case 'Low':
      default:
        return AppColors.success;
    }
  }

  /// Formats [date] as `dd MMM yyyy` (e.g. `09 Dec 2026`).
  static String formatShortDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _months[date.month - 1];
    return '$day $month ${date.year}';
  }

  /// Formats [date] as `dd MMM yyyy • hh:mm AM/PM` (e.g. `09 Dec 2026 • 02:54 PM`).
  static String formatDateTime(DateTime date) {
    final hour24 = date.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = (hour24 % 12 == 0 ? 12 : hour24 % 12).toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${formatShortDate(date)} • $hour12:$minute $period';
  }

  /// Builds a rounded lesion image thumbnail from base64 data URI or network URL.
  static Widget buildThumbnail(String imagePath, {double size = 64}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        color: Colors.grey.shade200,
        child: imagePath.startsWith('data:image')
            ? Image.memory(
                base64Decode(imagePath.split(',').last),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.image_not_supported,
                  color: Colors.grey,
                  size: 28,
                ),
              )
            : Image.network(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.image_not_supported,
                  color: Colors.grey,
                  size: 28,
                ),
              ),
      ),
    );
  }

  /// Reusable compact "Sort By" pill dropdown menu with overflow protection.
  static Widget buildSortButton<T>({
    required T selectedValue,
    required List<T> options,
    required String Function(T option) labelBuilder,
    required ValueChanged<T> onSelected,
  }) {
    return PopupMenuButton<T>(
      initialValue: selectedValue,
      tooltip: 'Sort By',
      onSelected: onSelected,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => options.map((option) {
        final isSelected = option == selectedValue;
        return PopupMenuItem<T>(
          value: option,
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.check_rounded : Icons.sort_rounded,
                size: 18,
                color: isSelected ? AppColors.primary : Colors.grey.shade500,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  labelBuilder(option),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort_rounded, size: 15, color: AppColors.primary),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                labelBuilder(selectedValue),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
