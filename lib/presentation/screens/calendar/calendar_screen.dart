import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../controllers/calendar_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/theme/app_theme.dart';
import '../settings/settings_screen.dart';
import 'add_edit_event_screen.dart';
import '../../widgets/event_card.dart';
import '../../../data/models/calendar_event_model.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final CalendarController controller = Get.put(CalendarController());
  final TextEditingController searchController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();
  bool _searchFocused = false;

  @override
  void initState() {
    super.initState();
    searchFocusNode.addListener(() {
      if (_searchFocused != searchFocusNode.hasFocus) {
        setState(() => _searchFocused = searchFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }

  void _clearSearch() {
    searchController.clear();
    controller.updateSearchQuery('');
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Responsive.spacing16,
        Responsive.spacing8,
        Responsive.spacing16,
        0,
      ),
      child: TextField(
        controller: searchController,
        focusNode: searchFocusNode,
        onTapOutside: (_) => searchFocusNode.unfocus(),
        onChanged: controller.updateSearchQuery,
        style: const TextStyle(color: AppTheme.textPrimary),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search events...',
          prefixIcon: const Icon(Icons.search, color: AppTheme.textSecondary),
          suffixIcon: Obx(
            () => controller.searchQuery.value.isEmpty && !_searchFocused
                ? const SizedBox.shrink()
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _clearSearch,
                    tooltip: 'Clear search',
                  ),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: Responsive.spacing16,
            vertical: Responsive.spacing12,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    final results = controller.searchResults;

    if (controller.searchQuery.value.trim().isEmpty) {
      return Center(
        child: Text(
          'Type to search all events',
          style: TextStyle(
            fontSize: Responsive.fontSize16,
            color: AppTheme.textSecondary,
          ),
        ),
      );
    }

    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: Responsive.getWidth(15),
              color: AppTheme.textSecondary,
            ),
            SizedBox(height: Responsive.spacing16),
            Text(
              'No matching events',
              style: TextStyle(
                fontSize: Responsive.fontSize16,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(Responsive.spacing16),
      itemCount: results.length,
      itemBuilder: (context, index) => _buildSearchResult(results[index]),
    );
  }

  Widget _buildSearchResult(CalendarEventModel event) {
    final subtitle = [
      DateFormat('EEE, MMM dd, yyyy').format(event.date),
      if (event.time != null) event.time!,
      if (event.location != null && event.location!.isNotEmpty) event.location!,
    ].join('  •  ');

    return Card(
      margin: EdgeInsets.only(bottom: Responsive.spacing12),
      child: ListTile(
        leading: Icon(
          Icons.event,
          color: AppTheme.accentColor,
          size: Responsive.iconSize24,
        ),
        title: Text(
          event.title,
          style: TextStyle(
            fontSize: Responsive.fontSize16,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: Responsive.fontSize14,
            color: AppTheme.textSecondary,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          _clearSearch();
          controller.goToEvent(event);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, size: Responsive.iconSize24),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.today, size: Responsive.iconSize24),
            onPressed: () {
              controller.focusedDay.value = DateTime.now();
              controller.selectedDay.value = DateTime.now();
            },
          ),
        ],
      ),
      body: Obx(() {
        final selectedDay = controller.selectedDay.value;
        final focusedDay = controller.focusedDay.value;

        if (_searchFocused || controller.searchQuery.value.trim().isNotEmpty) {
          return Column(
            children: [
              _buildSearchBar(),
              Expanded(child: _buildSearchResults()),
            ],
          );
        }

        return Column(
          children: [
            _buildSearchBar(),
            Card(
              margin: EdgeInsets.all(Responsive.spacing16),
              child: TableCalendar(
                firstDay: DateTime(2000),
                lastDay: DateTime(2100),
                focusedDay: focusedDay,
                selectedDayPredicate: (day) => isSameDay(selectedDay, day),
                onDaySelected: (selected, focused) {
                  controller.onDaySelected(selected, focused);
                },
                onPageChanged: (day) {
                  controller.focusedDay.value = day;
                },
                calendarFormat: CalendarFormat.month,
                headerStyle: HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(
                    fontSize: Responsive.fontSize18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                  leftChevronIcon: Icon(
                    Icons.chevron_left,
                    color: AppTheme.textPrimary,
                    size: Responsive.iconSize28,
                  ),
                  rightChevronIcon: Icon(
                    Icons.chevron_right,
                    color: AppTheme.textPrimary,
                    size: Responsive.iconSize28,
                  ),
                ),
                calendarStyle: CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: AppTheme.accentColor.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: const BoxDecoration(
                    color: AppTheme.accentColor,
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: const BoxDecoration(
                    color: AppTheme.successColor,
                    shape: BoxShape.circle,
                  ),
                  defaultTextStyle: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: Responsive.fontSize14,
                  ),
                  weekendTextStyle: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: Responsive.fontSize14,
                  ),
                  outsideTextStyle: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: Responsive.fontSize14,
                  ),
                ),
                daysOfWeekStyle: DaysOfWeekStyle(
                  weekdayStyle: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: Responsive.fontSize14,
                    fontWeight: FontWeight.w600,
                  ),
                  weekendStyle: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: Responsive.fontSize14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                eventLoader: (day) => controller.getEventsForDay(day),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: Responsive.spacing16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('EEEE, MMMM dd, yyyy').format(selectedDay),
                    style: TextStyle(
                      fontSize: Responsive.fontSize16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        Get.to(() => AddEditEventScreen(date: selectedDay)),
                    icon: Icon(Icons.add, size: Responsive.iconSize20),
                    label: const Text('Add Event'),
                  ),
                ],
              ),
            ),
            Divider(color: AppTheme.dividerColor, height: 1),
            Expanded(
              child: Builder(
                builder: (context) {
                  final events = controller.getEventsForDay(selectedDay);

                  if (events.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.event_available,
                            size: Responsive.getWidth(15),
                            color: AppTheme.textSecondary,
                          ),
                          SizedBox(height: Responsive.spacing16),
                          Text(
                            'No events for this day',
                            style: TextStyle(
                              fontSize: Responsive.fontSize16,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.all(Responsive.spacing16),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      return EventCard(event: events[index]);
                    },
                  );
                },
              ),
            ),
          ],
        );
      }),
      drawer: Drawer(
        backgroundColor: AppTheme.secondaryColor,
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(height: Responsive.spacing24),
              Icon(
                Icons.note_alt,
                size: Responsive.getWidth(20),
                color: AppTheme.accentColor,
              ),
              SizedBox(height: Responsive.spacing12),
              Text(
                'Notes App',
                style: TextStyle(
                  fontSize: Responsive.fontSize24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: Responsive.spacing32),
              Divider(color: AppTheme.dividerColor),
              ListTile(
                leading: Icon(
                  Icons.settings,
                  color: AppTheme.accentColor,
                  size: Responsive.iconSize24,
                ),
                title: Text(
                  'Settings & Backup',
                  style: TextStyle(
                    fontSize: Responsive.fontSize16,
                    color: AppTheme.textPrimary,
                  ),
                ),
                onTap: () {
                  Get.back();
                  Get.to(() => const SettingsScreen());
                },
              ),
              Divider(color: AppTheme.dividerColor),
            ],
          ),
        ),
      ),
    );
  }
}
