import 'package:flutter/material.dart';
import 'api_service.dart';
import 'category.dart';
import 'task.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.loadConfig();
  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo Hub Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00E5FF),
          brightness: Brightness.dark,
          background: const Color(0xFF0F172A), // Slate 900
          surface: const Color(0xFF1E293B), // Slate 800
          primary: const Color(0xFF00E5FF), // Neon Cyan
          secondary: const Color(0xFF8B5CF6), // Purple
        ),
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 32, color: Colors.white),
          titleLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 20, color: Colors.white),
          bodyLarge: TextStyle(fontSize: 16, color: Color(0xFF94A3B8)),
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  List<Category> _categories = [];
  List<Task> _tasks = [];
  bool _isLoading = true;
  bool _isServerOnline = false;

  // Filters & Sorting States
  Category? _selectedCategory; // Null represents 'All'
  String _searchQuery = '';
  String _selectedPriority = 'all'; // all, low, medium, high
  bool? _selectedStatus; // null = all, false = active, true = completed
  String _selectedOrdering = 'created_at'; // created_at, due_date, priority, title

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    setState(() {
      _isLoading = true;
    });

    final isOnline = await ApiService.checkConnection();
    setState(() {
      _isServerOnline = isOnline;
    });

    if (isOnline) {
      try {
        final categories = await ApiService.getCategories();
        final tasks = await ApiService.getTasks(
          categoryId: _selectedCategory?.id,
          isCompleted: _selectedStatus,
          priority: _selectedPriority,
          search: _searchQuery,
          ordering: _selectedOrdering,
        );

        setState(() {
          _categories = categories;
          _tasks = tasks;
          _isLoading = false;
        });
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackBar('Error fetching data: $e');
      }
    } else {
      setState(() {
        _categories = [];
        _tasks = [];
        _isLoading = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // --- API SETTINGS DIALOG ---
  void _openSettingsDialog() {
    final controller = TextEditingController(text: ApiService.baseUrl);
    bool checking = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Icons.settings, color: Color(0xFF00E5FF)),
                  const SizedBox(width: 8),
                  const Text('API Host Settings', style: TextStyle(color: Colors.white)),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Set your Django local server URL. Use http://10.0.2.2:8000 for Android emulator, or http://127.0.0.1:8000 for Web/iOS/Desktop.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      labelText: 'Server Base URL',
                      labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFF00E5FF)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFF475569)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Color(0xFF94A3B8))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: checking
                      ? null
                      : () async {
                          setDialogState(() {
                            checking = true;
                          });
                          await ApiService.saveConfig(controller.text);
                          final online = await ApiService.checkConnection();
                          setDialogState(() {
                            checking = false;
                          });
                          Navigator.pop(context);
                          _refreshData();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(online ? 'Connected to Django backend!' : 'Could not connect to URL.'),
                              backgroundColor: online ? Colors.green : Colors.red,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                  child: checking
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                      : const Text('Connect'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- ADD CATEGORY DIALOG ---
  void _openAddCategoryDialog() {
    final nameController = TextEditingController();
    String selectedColor = Category.availableColors.first;
    String selectedIcon = Category.availableIcons.keys.first;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Create Category', style: TextStyle(color: Colors.white)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Category Name',
                        labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF00E5FF)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF475569)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    const Text('Select Color', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: Category.availableColors.map((hex) {
                        final isSelected = hex == selectedColor;
                        final color = Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedColor = hex),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? Colors.white : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: isSelected ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text('Select Icon', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: Category.availableIcons.entries.map((entry) {
                        final isSelected = entry.key == selectedIcon;
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedIcon = entry.key),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF00E5FF).withOpacity(0.2) : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF00E5FF) : const Color(0xFF475569),
                              ),
                            ),
                            child: Icon(entry.value, color: isSelected ? const Color(0xFF00E5FF) : Colors.white),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Color(0xFF94A3B8))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) return;
                    try {
                      await ApiService.createCategory(
                        nameController.text.trim(),
                        selectedColor,
                        selectedIcon,
                      );
                      Navigator.pop(context);
                      _refreshData();
                    } catch (e) {
                      _showErrorSnackBar('Failed to create category: $e');
                    }
                  },
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- DYNAMIC BOTTOM SHEET FOR TASK CREATION / EDITING ---
  void _openTaskBottomSheet({Task? existingTask}) {
    final titleController = TextEditingController(text: existingTask?.title ?? '');
    final descController = TextEditingController(text: existingTask?.description ?? '');
    String selectedPriority = existingTask?.priority ?? 'medium';
    int? selectedCatId = existingTask?.categoryId ?? (_selectedCategory?.id);
    DateTime? selectedDate = existingTask?.dueDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                top: 24,
                left: 16,
                right: 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          existingTask == null ? 'Create New Task' : 'Edit Task',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.white),
                        ),
                        if (existingTask != null)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () async {
                              Navigator.pop(context);
                              _deleteTask(existingTask);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF00E5FF)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF475569)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF00E5FF)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF475569)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    const Text('Priority', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    Row(
                      children: ['low', 'medium', 'high'].map((prio) {
                        final isSelected = prio == selectedPriority;
                        Color pColor;
                        if (prio == 'high') {
                          pColor = Colors.redAccent;
                        } else if (prio == 'medium') {
                          pColor = Colors.orangeAccent;
                        } else {
                          pColor = Colors.greenAccent;
                        }
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4.0),
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: isSelected ? pColor.withOpacity(0.2) : Colors.transparent,
                                side: BorderSide(
                                  color: isSelected ? pColor : const Color(0xFF475569),
                                  width: isSelected ? 2 : 1,
                                ),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => setSheetState(() => selectedPriority = prio),
                              child: Text(
                                prio.toUpperCase(),
                                style: TextStyle(
                                  color: isSelected ? pColor : Colors.white,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    const Text('Category', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          GestureDetector(
                            onTap: () => setSheetState(() => selectedCatId = null),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: selectedCatId == null ? const Color(0xFF00E5FF).withOpacity(0.2) : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: selectedCatId == null ? const Color(0xFF00E5FF) : const Color(0xFF475569),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Text('None', style: TextStyle(color: Colors.white)),
                            ),
                          ),
                          ..._categories.map((cat) {
                            final isSelected = cat.id == selectedCatId;
                            return GestureDetector(
                              onTap: () => setSheetState(() => selectedCatId = cat.id),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                decoration: BoxDecoration(
                                  color: isSelected ? cat.colorValue.withOpacity(0.2) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected ? cat.colorValue : const Color(0xFF475569),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(cat.iconData, size: 16, color: isSelected ? cat.colorValue : Colors.white),
                                    const SizedBox(width: 6),
                                    Text(cat.name, style: TextStyle(color: isSelected ? cat.colorValue : Colors.white)),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Due Date', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: const BorderSide(color: Color(0xFF475569)),
                      ),
                      leading: const Icon(Icons.calendar_today, color: Color(0xFF00E5FF)),
                      title: Text(
                        selectedDate == null 
                            ? 'No due date set' 
                            : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} ${selectedDate!.hour.toString().padLeft(2, '0')}:${selectedDate!.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(color: Colors.white),
                      ),
                      trailing: selectedDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.redAccent),
                              onPressed: () => setSheetState(() => selectedDate = null),
                            )
                          : null,
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? DateTime.now(),
                          firstDate: DateTime.now().subtract(const Duration(days: 365)),
                          lastDate: DateTime.now().add(const Duration(days: 3650)),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.dark(
                                  primary: Color(0xFF00E5FF),
                                  onPrimary: Colors.black,
                                  surface: Color(0xFF1E293B),
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (date != null) {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.fromDateTime(selectedDate ?? DateTime.now()),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: const ColorScheme.dark(
                                    primary: Color(0xFF00E5FF),
                                    onPrimary: Colors.black,
                                    surface: Color(0xFF1E293B),
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (time != null) {
                            setSheetState(() {
                              selectedDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                            });
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E5FF),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () async {
                          if (titleController.text.trim().isEmpty) return;
                          
                          try {
                            if (existingTask == null) {
                              // Create
                              final newTask = Task(
                                id: 0,
                                title: titleController.text.trim(),
                                description: descController.text.trim(),
                                isCompleted: false,
                                priority: selectedPriority,
                                dueDate: selectedDate,
                                categoryId: selectedCatId,
                                createdAt: DateTime.now(),
                                updatedAt: DateTime.now(),
                              );
                              await ApiService.createTask(newTask);
                            } else {
                              // Update
                              final updatedTask = existingTask.copyWith(
                                title: titleController.text.trim(),
                                description: descController.text.trim(),
                                priority: selectedPriority,
                                dueDate: selectedDate,
                                categoryId: selectedCatId,
                                updatedAt: DateTime.now(),
                              );
                              await ApiService.updateTask(updatedTask);
                            }
                            Navigator.pop(context);
                            _refreshData();
                          } catch (e) {
                            _showErrorSnackBar('Failed to save task: $e');
                          }
                        },
                        child: Text(
                          existingTask == null ? 'Create Task' : 'Save Changes',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- TASK METHODS ---
  
  Future<void> _toggleTaskStatus(Task task) async {
    final updatedTask = task.copyWith(isCompleted: !task.isCompleted);
    // Optimistic UI update
    setState(() {
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _tasks[index] = updatedTask;
      }
    });

    try {
      await ApiService.updateTask(updatedTask);
      _refreshData();
    } catch (e) {
      _showErrorSnackBar('Failed to update task: $e');
      // Rollback
      _refreshData();
    }
  }

  Future<void> _deleteTask(Task task) async {
    // Optimistic delete
    setState(() {
      _tasks.removeWhere((t) => t.id == task.id);
    });

    try {
      await ApiService.deleteTask(task.id);
      
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${task.title}" deleted'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'UNDO',
            textColor: const Color(0xFF00E5FF),
            onPressed: () async {
              try {
                await ApiService.createTask(task);
                _refreshData();
              } catch (e) {
                _showErrorSnackBar('Failed to restore task: $e');
              }
            },
          ),
        ),
      );
    } catch (e) {
      _showErrorSnackBar('Failed to delete task: $e');
      _refreshData();
    }
  }

  Future<void> _deleteCategoryDialog(Category category) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: Text('Delete "${category.name}"?', style: const TextStyle(color: Colors.white)),
          content: const Text(
            'This will untag all tasks inside this category. The tasks themselves will not be deleted.',
            style: TextStyle(color: Color(0xFF94A3B8)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Color(0xFF94A3B8))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () async {
                try {
                  await ApiService.deleteCategory(category.id);
                  Navigator.pop(context);
                  setState(() {
                    if (_selectedCategory?.id == category.id) {
                      _selectedCategory = null;
                    }
                  });
                  _refreshData();
                } catch (e) {
                  _showErrorSnackBar('Failed to delete category: $e');
                }
              },
              child: const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // --- STATS HELPER ---
  double get _completionRate {
    if (_tasks.isEmpty) return 0.0;
    final completed = _tasks.where((t) => t.isCompleted).length;
    return completed / _tasks.length;
  }

  int get _pendingCount => _tasks.where((t) => !t.isCompleted).length;
  int get _completedCount => _tasks.where((t) => t.isCompleted).length;
  int get _overdueCount {
    final now = DateTime.now();
    return _tasks.where((t) => !t.isCompleted && t.dueDate != null && t.dueDate!.isBefore(now)).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: _isLoading 
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)))
                  : !_isServerOnline 
                      ? _buildOfflineScreen()
                      : RefreshIndicator(
                          onRefresh: _refreshData,
                          color: const Color(0xFF00E5FF),
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              _buildStatsCard(),
                              const SizedBox(height: 24),
                              _buildCategoriesSection(),
                              const SizedBox(height: 24),
                              _buildSearchAndFilters(),
                              const SizedBox(height: 16),
                              _buildTaskList(),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: _isServerOnline
          ? FloatingActionButton(
              backgroundColor: const Color(0xFF00E5FF),
              foregroundColor: Colors.black,
              onPressed: () => _openTaskBottomSheet(),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.add, size: 28),
            )
          : null,
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        border: Border(bottom: BorderSide(color: Color(0xFF1E293B), width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Todo Hub',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Manage your tasks dynamically',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ),
          // Connection Status indicator
          GestureDetector(
            onTap: _openSettingsDialog,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _isServerOnline ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _isServerOnline ? Colors.green.withOpacity(0.5) : Colors.red.withOpacity(0.5),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _isServerOnline ? Colors.green : Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isServerOnline ? 'Online' : 'Offline',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _isServerOnline ? Colors.green : Colors.red,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.settings, 
                    size: 14, 
                    color: _isServerOnline ? Colors.green : Colors.red
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.redAccent.withOpacity(0.3), width: 3),
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 64,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Cannot Connect to Server',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Host: ${ApiService.baseUrl}',
              style: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8), fontFamily: 'monospace'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Please ensure that your Django backend is running and that your host configuration points to the correct network IP.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E5FF),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _openSettingsDialog,
              icon: const Icon(Icons.settings),
              label: const Text('Update Connection Settings', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _refreshData,
              icon: const Icon(Icons.refresh, color: Color(0xFF00E5FF)),
              label: const Text('Retry Connection', style: TextStyle(color: Color(0xFF00E5FF))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    final compRate = _completionRate;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1E293B),
            const Color(0xFF0F172A).withOpacity(0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF334155), width: 1),
      ),
      child: Row(
        children: [
          // Circular progress chart
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: compRate,
                  strokeWidth: 10,
                  backgroundColor: const Color(0xFF334155),
                  color: const Color(0xFF00E5FF),
                ),
              ),
              Text(
                '${(compRate * 100).toInt()}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(width: 24),
          // Stats figures
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Task Progress',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMiniStat('Pending', _pendingCount, Colors.orangeAccent),
                    _buildMiniStat('Done', _completedCount, Colors.greenAccent),
                    _buildMiniStat('Overdue', _overdueCount, Colors.redAccent),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, int value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value.toString(),
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  Widget _buildCategoriesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Categories',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            TextButton.icon(
              onPressed: _openAddCategoryDialog,
              icon: const Icon(Icons.add, size: 16, color: Color(0xFF00E5FF)),
              label: const Text('Add', style: TextStyle(color: Color(0xFF00E5FF), fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 90,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // 'ALL' category item
              _buildCategoryCard(
                category: null,
                isSelected: _selectedCategory == null,
                icon: Icons.grid_view_rounded,
                color: const Color(0xFF00E5FF),
                name: 'All Tasks',
                count: _tasks.length,
              ),
              // Dynamic category items
              ..._categories.map((cat) {
                final isSelected = _selectedCategory?.id == cat.id;
                return GestureDetector(
                  onLongPress: () => _deleteCategoryDialog(cat),
                  child: _buildCategoryCard(
                    category: cat,
                    isSelected: isSelected,
                    icon: cat.iconData,
                    color: cat.colorValue,
                    name: cat.name,
                    count: cat.tasksCount,
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryCard({
    required Category? category,
    required bool isSelected,
    required IconData icon,
    required Color color,
    required String name,
    required int count,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = category;
        });
        _refreshData();
      },
      child: Container(
        width: 110,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : const Color(0xFF334155),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected 
              ? [BoxShadow(color: color.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 20),
                Text(
                  count.toString(),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
                ),
              ],
            ),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Column(
      children: [
        // Search Input
        TextField(
          controller: _searchController,
          onChanged: (val) {
            setState(() {
              _searchQuery = val;
            });
            _refreshData();
          },
          decoration: InputDecoration(
            hintText: 'Search tasks...',
            hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
            prefixIcon: const Icon(Icons.search, color: Color(0xFF64748B)),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Color(0xFF64748B)),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                      _refreshData();
                    },
                  )
                : null,
            filled: true,
            fillColor: const Color(0xFF1E293B),
            contentPadding: const EdgeInsets.symmetric(vertical: 0),
            focusedBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Color(0xFF334155)),
              borderRadius: BorderRadius.circular(12),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Color(0xFF1E293B)),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
        const SizedBox(height: 12),
        // Filter and Sort Chips Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              // Status Filters (All / Active / Completed)
              _buildFilterSelector<bool?>(
                label: 'Status: ',
                value: _selectedStatus,
                items: [
                  DropdownMenuItem(value: null, child: const Text('All')),
                  DropdownMenuItem(value: false, child: const Text('Active')),
                  DropdownMenuItem(value: true, child: const Text('Completed')),
                ],
                onChanged: (val) {
                  setState(() => _selectedStatus = val);
                  _refreshData();
                },
              ),
              const SizedBox(width: 8),
              // Priority Filter
              _buildFilterSelector<String>(
                label: 'Priority: ',
                value: _selectedPriority,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'low', child: Text('Low')),
                  DropdownMenuItem(value: 'medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'high', child: Text('High')),
                ],
                onChanged: (val) {
                  setState(() => _selectedPriority = val!);
                  _refreshData();
                },
              ),
              const SizedBox(width: 8),
              // Sort Option
              _buildFilterSelector<String>(
                label: 'Sort: ',
                value: _selectedOrdering,
                items: const [
                  DropdownMenuItem(value: 'created_at', child: Text('Newest')),
                  DropdownMenuItem(value: 'due_date', child: Text('Due Date')),
                  DropdownMenuItem(value: 'priority', child: Text('Priority')),
                  DropdownMenuItem(value: 'title', child: Text('Alphabetical')),
                ],
                onChanged: (val) {
                  setState(() => _selectedOrdering = val!);
                  _refreshData();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterSelector<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              items: items,
              onChanged: onChanged,
              icon: const Icon(Icons.arrow_drop_down, size: 16, color: Colors.white),
              style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
              dropdownColor: const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList() {
    if (_tasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40.0),
          child: Column(
            children: [
              Icon(Icons.assignment_turned_in_outlined, size: 48, color: const Color(0xFF334155)),
              const SizedBox(height: 12),
              const Text(
                'No Tasks Found',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Add tasks or adjust filters to view items.',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _tasks.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final task = _tasks[index];
        return _buildTaskCard(task);
      },
    );
  }

  Widget _buildTaskCard(Task task) {
    // Determine priority color
    Color priorityColor;
    if (task.priority == 'high') {
      priorityColor = Colors.redAccent;
    } else if (task.priority == 'medium') {
      priorityColor = Colors.orangeAccent;
    } else {
      priorityColor = Colors.greenAccent;
    }

    final hasDueDate = task.dueDate != null;
    final isOverdue = hasDueDate && !task.isCompleted && task.dueDate!.isBefore(DateTime.now());

    return Dismissible(
      key: Key(task.id.toString()),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      direction: DismissDirection.endToStart,
      onDismissed: (dir) => _deleteTask(task),
      child: GestureDetector(
        onTap: () => _openTaskBottomSheet(existingTask: task),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(16),
            border: Border(
              left: BorderSide(color: priorityColor, width: 5),
              top: const BorderSide(color: Color(0xFF334155)),
              right: const BorderSide(color: Color(0xFF334155)),
              bottom: const BorderSide(color: Color(0xFF334155)),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Custom checkbox
                GestureDetector(
                  onTap: () => _toggleTaskStatus(task),
                  child: Container(
                    margin: const EdgeInsets.only(top: 2, right: 12),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: task.isCompleted ? const Color(0xFF00E5FF) : const Color(0xFF64748B),
                        width: 2,
                      ),
                      color: task.isCompleted ? const Color(0xFF00E5FF).withOpacity(0.2) : Colors.transparent,
                    ),
                    child: task.isCompleted
                        ? const Icon(Icons.check, size: 14, color: Color(0xFF00E5FF))
                        : null,
                  ),
                ),
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: task.isCompleted ? const Color(0xFF64748B) : Colors.white,
                          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (task.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          task.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: task.isCompleted ? const Color(0xFF475569) : const Color(0xFF94A3B8),
                            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      // Badges Row
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          // Category Badge
                          if (task.categoryDetail != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: task.categoryDetail!.colorValue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    task.categoryDetail!.iconData, 
                                    size: 10, 
                                    color: task.categoryDetail!.colorValue
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    task.categoryDetail!.name,
                                    style: TextStyle(
                                      fontSize: 10, 
                                      fontWeight: FontWeight.bold, 
                                      color: task.categoryDetail!.colorValue
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // Due Date Badge
                          if (hasDueDate)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isOverdue 
                                    ? Colors.redAccent.withOpacity(0.1) 
                                    : const Color(0xFF334155).withOpacity(0.5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.access_time_rounded, 
                                    size: 10, 
                                    color: isOverdue ? Colors.redAccent : const Color(0xFF94A3B8)
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${task.dueDate!.day}/${task.dueDate!.month} ${task.dueDate!.hour.toString().padLeft(2, '0')}:${task.dueDate!.minute.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      fontSize: 10, 
                                      color: isOverdue ? Colors.redAccent : const Color(0xFF94A3B8),
                                      fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // Priority Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: priorityColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              task.priority.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10, 
                                fontWeight: FontWeight.bold, 
                                color: priorityColor
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
