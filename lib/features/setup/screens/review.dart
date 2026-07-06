
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../cubits/profile_cubit.dart';
import '../cubits/profile_state.dart';
import '../../../features/nutration/screens/nutrationHome.dart'; // استيراد HomeScreen
class ReviewDetailsScreen extends StatelessWidget {
  const ReviewDetailsScreen({super.key});

  static const Color primaryGreen = Color(0xFF8BC53F);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listener: (context, state) {
          if (state is ProfileSetupSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: primaryGreen,
              ),
            );
            // Clears the whole setup-wizard stack (Personal → Body → Goals →
            // Targets → Preferences → Review) instead of just swapping out
            // this screen — pushReplacement alone left those screens buried
            // under Home, so any later `popUntil(isFirst)` (e.g. tapping the
            // Dashboard tab from Meal Plan) landed back on the first setup
            // screen instead of the dashboard.
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
              (route) => false,
            );
          } else if (state is ProfileSetupError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error),
                backgroundColor: Colors.red,
              ),
            );
          } else if (state is AllergyAddError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    'Failed to add ${state.allergyName}: ${state.error}'),
                backgroundColor: Colors.red,
              ),
            );
          } else if (state is AllergyAddedSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Added ${state.allergyName} successfully'),
                backgroundColor: primaryGreen,
              ),
            );
          }
        },
        builder: (context, state) {
          final cubit = context.read<ProfileCubit>();

          // ✅ عرض جميع البيانات بما فيها الدولة والمنطقة الزمنية
          final details = [
            {'icon': 'person', 'label': 'Username', 'value': cubit.username},
            {
              'icon': 'calendar',
              'label': 'Date of Birth',
              'value': cubit.formattedDateOfBirth
            },
            {'icon': 'gender', 'label': 'Gender', 'value': cubit.gender},
            {
              'icon': 'country',
              'label': 'Country',
              'value': cubit.country != 'Not selected' ? cubit.country : 'Not selected'
            },
            {
              'icon': 'timezone',
              'label': 'Time Zone',
              'value': cubit.timeZone
            },
            {'icon': 'goals', 'label': 'Your goals', 'value': cubit.goal},
            {'icon': 'height', 'label': 'Height', 'value': cubit.heightWithUnit},
            {'icon': 'weight', 'label': 'Weight', 'value': cubit.weightWithUnit},
            {
              'icon': 'waist',
              'label': 'Waistline',
              'value': cubit.waistlineWithUnit
            },
            {
              'icon': 'target',
              'label': 'Target Weight',
              'value': cubit.targetWeightWithUnit
            },
            {
              'icon': 'activity',
              'label': 'Activity Level',
              'value': cubit.activityLevelName
            },
            {
              'icon': 'allergy',
              'label': 'Allergies',
              'value': cubit.getAllergiesNames()
            },
            {
              'icon': 'diet',
              'label': 'Diet Preference',
              'value': cubit.diet
            },
            {
              'icon': 'skill',
              'label': 'Cooking Skill',
              'value': cubit.cookingSkill
            },
            {
              'icon': 'pace',
              'label': 'Progress Pace',
              'value': cubit.progressPace
            },
          ];

          return SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Icon(Icons.arrow_back,
                              color: Colors.black87, size: 24),
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Review Your Details',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Please review your information\nbefore we create your plan.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FAF0),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const Icon(Icons.assignment_outlined,
                                  color: primaryGreen, size: 40),
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: const BoxDecoration(
                                    color: primaryGreen,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.check,
                                      color: Colors.white, size: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ...details.map((item) => _buildDetailRow(
                      icon: _getIcon(item['icon']!),
                      label: item['label']!,
                      value: item['value']!,
                    )),
                    const SizedBox(height: 40),
                    if (state is ProfileSubmitting)
                      const Center(child: CircularProgressIndicator())
                    else
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(30),
                              onTap: () => cubit.submitProfile(context),
                              child: const Center(
                                child: Text(
                                  'Looks Good',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.refresh, size: 14, color: Colors.grey),
                        SizedBox(width: 4),
                        Text(
                          'You can always update this later in settings',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _getIcon(String key) {
    switch (key) {
      case 'person':
        return Icons.person_outline;
      case 'calendar':
        return Icons.cake_outlined;
      case 'gender':
        return Icons.wc_outlined;
      case 'country':
        return Icons.public;
      case 'timezone':
        return Icons.access_time;
      case 'goals':
        return Icons.flag_outlined;
      case 'height':
        return Icons.height;
      case 'weight':
        return Icons.monitor_weight_outlined;
      case 'waist':
        return Icons.straighten;
      case 'target':
        return Icons.track_changes;
      case 'activity':
        return Icons.bolt_outlined;
      case 'allergy':
        return Icons.ac_unit;
      case 'diet':
        return Icons.restaurant_menu;
      case 'skill':
        return Icons.restaurant;
      case 'pace':
        return Icons.speed;
      default:
        return Icons.info_outline;
    }
  }

  Widget _buildDetailRow(
      {required IconData icon,
        required String label,
        required String value}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: primaryGreen, size: 20),
              const SizedBox(width: 12),
              // label is always a short, fixed string ("Allergies",
              // "Height", ...) — it doesn't need to flex. value can be
              // arbitrarily long (e.g. every allergy comma-joined), so
              // *that* side needs to be the Expanded/wrapping one.
              // Previously this was reversed: the unconstrained value took
              // its full intrinsic width first, leaving the Expanded label
              // with ~zero space, which made Flutter wrap "Allergies"
              // one character per line, and the value itself still
              // overflowed off the right edge of the screen.
              Text(
                label,
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFF0F0F0)),
      ],
    );
  }
}