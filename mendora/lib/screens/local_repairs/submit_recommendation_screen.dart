import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../models/local_repair_place.dart';
import '../../providers/mendora_provider.dart';

class SubmitRecommendationScreen extends StatefulWidget {
  const SubmitRecommendationScreen({
    super.key,
    this.initialCategoryId,
  });

  final String? initialCategoryId;

  @override
  State<SubmitRecommendationScreen> createState() =>
      _SubmitRecommendationScreenState();
}

class _SubmitRecommendationScreenState
    extends State<SubmitRecommendationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _hoursController =
      TextEditingController(text: '9:00 AM – 7:00 PM');
  final TextEditingController _specialtiesController = TextEditingController();
  final TextEditingController _summaryController = TextEditingController();

  late String _selectedCategoryId;
  int _rating = 5;
  bool _isOpenNow = true;
  bool _isSubmitting = false;
  bool _isFetchingGps = false;
  double? _latitude;
  double? _longitude;

  static final RegExp _phoneAllowedRegex = RegExp(r'^[0-9+\-\s()]+$');

  @override
  void initState() {
    super.initState();
    final provider = context.read<MendoraProvider>();
    if (widget.initialCategoryId != null &&
        provider.categories.any((c) => c.id == widget.initialCategoryId)) {
      _selectedCategoryId = widget.initialCategoryId!;
    } else if (provider.categories.isNotEmpty) {
      _selectedCategoryId = provider.categories.first.id;
    } else {
      _selectedCategoryId = 'mobile';
    }

    final userCity = provider.userProfile?.location ?? '';
    if (userCity.isNotEmpty) {
      _cityController.text = userCity;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _priceController.dispose();
    _hoursController.dispose();
    _specialtiesController.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  List<String> get _parsedSpecialties => _specialtiesController.text
      .split(',')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  String get _ratingLabel => switch (_rating) {
        5 => 'Excellent',
        4 => 'Very good',
        3 => 'Good',
        2 => 'Fair',
        _ => 'Poor',
      };

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    if (!_phoneAllowedRegex.hasMatch(trimmed)) {
      return 'Use digits, spaces, +, -, or parentheses only';
    }
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 7 || digits.length > 15) {
      return 'Enter a valid phone number (7–15 digits)';
    }
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final priceText = _priceController.text.trim();
      final hoursText = _hoursController.text.trim();
      final newPlace = LocalRepairPlace(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        name: _nameController.text.trim(),
        categoryId: _selectedCategoryId,
        rating: _rating.toDouble(),
        reviewCount: 1,
        distanceKm: 1.0,
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        phone: _phoneController.text.trim(),
        priceHint: priceText.isEmpty ? 'Call for quote' : priceText,
        isOpenNow: _isOpenNow,
        hoursLabel: hoursText.isEmpty ? '9:00 AM – 7:00 PM' : hoursText,
        verified: false,
        specialties: _parsedSpecialties,
        summary: _summaryController.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
      );

      final result =
          await context.read<MendoraProvider>().submitLocalRepair(newPlace);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.savedToFirebase
                ? 'Published "${newPlace.name}" to Firebase!'
                : 'Added "${newPlace.name}" locally. ${result.notice ?? ''}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<MendoraProvider>();
    final isLive = provider.isLocalRepairsFromFirebase;
    final specialties = _parsedSpecialties;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Modern blue header banner
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: isDark
                      ? AppColors.heroGradientDark
                      : AppColors.heroGradient,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingMd,
                      8,
                      AppConstants.spacingMd,
                      26,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: 'Back',
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            'Recommend a Repair Pro',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            'Share a trusted shop or technician with the Mendora community.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.white.withAlpha(220),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  children: [
                    // Destination status indicator
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (isLive ? AppColors.success : AppColors.primary)
                            .withAlpha(20),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (isLive ? AppColors.success : AppColors.primary)
                              .withAlpha(70),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isLive
                                ? Icons.cloud_upload_outlined
                                : Icons.smartphone_rounded,
                            size: 18,
                            color:
                                isLive ? AppColors.success : AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isLive
                                  ? 'Publishes directly to Firebase Firestore.'
                                  : 'Saves on device right away (connect Firebase to share live).',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),

                    // Crisp elevated white form card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: theme.colorScheme.outline),
                        boxShadow: isDark ? null : AppColors.cardShadowLight,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Shop or technician name',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Please enter the shop or technician name';
                                }
                                if (trimmed.length < 3) {
                                  return 'Name must be at least 3 characters';
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                hintText: 'e.g. Precision Mobile Fix',
                                prefixIcon: Icon(
                                  Icons.storefront_outlined,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            Text(
                              'Repair category',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              value: _selectedCategoryId,
                              decoration: InputDecoration(
                                prefixIcon: Icon(
                                  Icons.category_outlined,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              items: provider.categories
                                  .map(
                                    (category) => DropdownMenuItem<String>(
                                      value: category.id,
                                      child: Text(category.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _selectedCategoryId = value);
                                }
                              },
                            ),
                            const SizedBox(height: 16),

                            Text(
                              'Your rating',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  ...List.generate(5, (index) {
                                    final star = index + 1;
                                    final selected = star <= _rating;
                                    return IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          setState(() => _rating = star),
                                      tooltip: 'Rate $star stars',
                                      icon: Icon(
                                        selected
                                            ? Icons.star_rounded
                                            : Icons.star_outline_rounded,
                                        color: selected
                                            ? AppColors.warning
                                            : theme.textTheme.bodySmall?.color,
                                        size: 28,
                                      ),
                                    );
                                  }),
                                  const Spacer(),
                                  Text(
                                    '$_rating.0 • $_ratingLabel',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            Text(
                              'Street address',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _addressController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if ((value?.trim() ?? '').isEmpty) {
                                  return 'Please enter the street address';
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                hintText: 'e.g. 42 Market Street',
                                prefixIcon: Icon(
                                  Icons.location_on_outlined,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'City / Area',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _cityController,
                                        textCapitalization:
                                            TextCapitalization.words,
                                        textInputAction: TextInputAction.next,
                                        validator: (value) {
                                          if ((value?.trim() ?? '').isEmpty) {
                                            return 'Required';
                                          }
                                          return null;
                                        },
                                        decoration: const InputDecoration(
                                          hintText: 'Downtown',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Price hint',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _priceController,
                                        textInputAction: TextInputAction.next,
                                        decoration: const InputDecoration(
                                          hintText: 'From \$30',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _isFetchingGps
                                  ? null
                                  : () async {
                                      setState(() => _isFetchingGps = true);
                                      final res = await context
                                          .read<MendoraProvider>()
                                          .fetchCurrentCoordinates();
                                      if (!mounted) {
                                        return;
                                      }
                                      setState(() {
                                        _isFetchingGps = false;
                                        if (res.coordinates != null) {
                                          _latitude =
                                              res.coordinates!.latitude;
                                          _longitude =
                                              res.coordinates!.longitude;
                                        }
                                      });
                                      if (!res.isSuccess && context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              res.errorMessage ??
                                                  'Unable to read GPS location.',
                                            ),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      }
                                    },
                              icon: _isFetchingGps
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      _latitude != null
                                          ? Icons.check_circle_rounded
                                          : Icons.my_location_rounded,
                                      size: 18,
                                      color: _latitude != null
                                          ? AppColors.success
                                          : theme.colorScheme.primary,
                                    ),
                              label: Text(
                                _latitude != null && _longitude != null
                                    ? 'GPS attached (${_latitude!.toStringAsFixed(3)}, ${_longitude!.toStringAsFixed(3)})'
                                    : 'Attach current GPS coordinates (optional)',
                              ),
                            ),
                            const SizedBox(height: 16),

                            Text(
                              'Phone number (optional)',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              validator: _validatePhone,
                              decoration: InputDecoration(
                                hintText: '+1 555 234 5678',
                                prefixIcon: Icon(
                                  Icons.phone_outlined,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            Text(
                              'Opening hours',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _hoursController,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                hintText: '9:00 AM – 7:00 PM',
                                prefixIcon: Icon(
                                  Icons.schedule_rounded,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Currently open for walk-ins',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              value: _isOpenNow,
                              onChanged: (value) =>
                                  setState(() => _isOpenNow = value),
                            ),
                            const SizedBox(height: 6),

                            Text(
                              'Specialties (comma-separated)',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _specialtiesController,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Screen repair, Battery swap',
                                prefixIcon: Icon(
                                  Icons.build_outlined,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            if (specialties.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: specialties
                                    .map((tag) => Chip(label: Text(tag)))
                                    .toList(),
                              ),
                            ],
                            const SizedBox(height: 16),

                            Text(
                              'Short review (optional)',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _summaryController,
                              maxLines: 3,
                              maxLength: 200,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: const InputDecoration(
                                hintText:
                                    'Why do you recommend this repair shop?',
                              ),
                            ),
                            const SizedBox(height: 14),

                            FilledButton(
                              onPressed: _isSubmitting ? null : _submit,
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.send_rounded, size: 18),
                                        SizedBox(width: 8),
                                        Text('Submit Recommendation'),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
