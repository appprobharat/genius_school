import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:genius_school/api_service.dart';

class TeacherAddComplaintPage extends StatefulWidget {
  const TeacherAddComplaintPage({super.key});

  @override
  State<TeacherAddComplaintPage> createState() =>
      _TeacherAddComplaintPageState();
}

class _TeacherAddComplaintPageState extends State<TeacherAddComplaintPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController descriptionController = TextEditingController();

  // ================= CLASS =================

  List<Map<String, dynamic>> classList = [];
  int? selectedClassId;
  bool loadingClass = false;

  // ================= SECTION =================

  List<Map<String, dynamic>> sectionList = [];
  int? selectedSectionId;
  String? selectedSection;
  bool loadingSection = false;

  // ================= STUDENTS =================

  List<dynamic> students = [];
  int? selectedStudentId;
  bool isLoadingStudents = false;

  // ================= SUBMIT =================

  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    fetchClasses();
  }

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  // ================= FETCH CLASSES =================

  Future<void> fetchClasses() async {
    if (!mounted) return;

    setState(() => loadingClass = true);

    try {
      final res = await ApiService.post(context, "/get_class");

      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);

        if (!mounted) return;

        setState(() {
          classList = List<Map<String, dynamic>>.from(decoded);
        });
      }
    } catch (e) {
      debugPrint("❌ FETCH CLASS ERROR: $e");
    }

    if (mounted) {
      setState(() => loadingClass = false);
    }
  }

  // ================= FETCH SECTIONS =================

  Future<void> fetchSections(int classId) async {
    if (!mounted) return;

    setState(() {
      loadingSection = true;
      sectionList.clear();
      selectedSection = null;
      selectedSectionId = null;

      students.clear();
      selectedStudentId = null;
    });

    try {
      final res = await ApiService.post(
        context,
        "/get_section",
        body: {"ClassId": classId},
      );

      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);

        if (!mounted) return;

        setState(() {
          sectionList = List<Map<String, dynamic>>.from(decoded);
        });
      }
    } catch (e) {
      debugPrint("❌ FETCH SECTION ERROR: $e");
    }

    if (mounted) {
      setState(() => loadingSection = false);
    }
  }

  // ================= FETCH STUDENTS =================

  Future<void> fetchStudents() async {
    if (selectedClassId == null || selectedSectionId == null) {
      return;
    }

    if (!mounted) return;

    setState(() {
      isLoadingStudents = true;
      students.clear();
      selectedStudentId = null;
    });

    try {
      final response = await ApiService.post(
        context,
        '/get_student',
        body: {"class_id": selectedClassId, "section_id": selectedSectionId},
      );

      if (response == null || !mounted) return;

      debugPrint("🟢 STUDENT STATUS: ${response.statusCode}");
      debugPrint("📦 STUDENT BODY: ${response.body}");

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        setState(() {
          students = decoded is List ? decoded : [];
          isLoadingStudents = false;
        });

        debugPrint("📊 STUDENT COUNT: ${students.length}");
      } else {
        setState(() {
          students = [];
          isLoadingStudents = false;
        });

        _showSnackBar("Failed to load students");
      }
    } catch (e) {
      debugPrint("❌ FETCH STUDENT ERROR: $e");

      if (!mounted) return;

      setState(() {
        students.clear();
        isLoadingStudents = false;
      });

      _showSnackBar("Error loading students");
    }
  }
  // ================= SUBMIT COMPLAINT =================

  Future<void> submitComplaint() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedStudentId == null) {
      _showSnackBar("Please select a student");
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final response = await ApiService.post(
        context,
        '/teacher/complaint/store',
        body: {
          'StudentId': selectedStudentId.toString(),
          'Description': descriptionController.text.trim(),
        },
      );

      if (response == null || !mounted) {
        if (mounted) {
          setState(() => isSubmitting = false);
        }
        return;
      }

      debugPrint("🟢 STATUS: ${response.statusCode}");
      debugPrint("📦 BODY: ${response.body}");

      final decoded = jsonDecode(response.body);

      if (!mounted) return;

      setState(() => isSubmitting = false);

      if (response.statusCode == 200 && decoded['status'] == true) {
        _showSnackBar(decoded['message'] ?? "Complaint submitted");

        Navigator.pop(context, true);
      } else {
        _showSnackBar(decoded['message'] ?? "Submission failed");
      }
    } catch (e) {
      debugPrint("❌ SUBMIT ERROR: $e");

      if (!mounted) return;

      setState(() => isSubmitting = false);

      _showSnackBar("Something went wrong");
    }
  }

  // ================= SNACKBAR =================

  void _showSnackBar(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Add Complaint",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Form(
          key: _formKey,

          child: SingleChildScrollView(
            child: Column(
              children: [
                // ================= CLASS DROPDOWN =================
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: selectedClassId,
                        isExpanded: true,

                        decoration: InputDecoration(
                          labelText: "Select Class",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),

                        hint: Text(
                          loadingClass ? "Loading classes..." : "Select Class",
                        ),

                        items: classList.map((item) {
                          final id = int.tryParse(item['id'].toString());

                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(item['Class']?.toString() ?? ''),
                          );
                        }).toList(),

                        onChanged: loadingClass
                            ? null
                            : (value) {
                                if (value == null) return;

                                setState(() {
                                  selectedClassId = value;
                                  sectionList.clear();
                                  selectedSectionId = null;
                                  students.clear();
                                  selectedStudentId = null;
                                });

                                fetchSections(value);
                              },

                        validator: (value) {
                          if (value == null) {
                            return "Please select class";
                          }
                          return null;
                        },
                      ),
                    ),

                    const SizedBox(width: 10),

                    // ================= SECTION DROPDOWN =================
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: selectedSectionId,
                        isExpanded: true,

                        decoration: InputDecoration(
                          labelText: "Select Section",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),

                        hint: Text(
                          selectedClassId == null
                              ? "First select class"
                              : loadingSection
                              ? "Loading sections..."
                              : "Select Section",
                        ),

                        items: sectionList.map((item) {
                          final id = int.tryParse(item['id'].toString());

                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(item['SectionName']?.toString() ?? ''),
                          );
                        }).toList(),

                        onChanged: selectedClassId == null || loadingSection
                            ? null
                            : (value) {
                                if (value == null) return;

                                setState(() {
                                  selectedSectionId = value;
                                  students.clear();
                                  selectedStudentId = null;
                                });

                                fetchStudents();
                              },

                        validator: (value) {
                          if (value == null) {
                            return "Please select section";
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ================= STUDENT DROPDOWN =================
                DropdownButtonFormField<int>(
                  value: selectedStudentId,
                  isExpanded: true,

                  hint: Text(
                    selectedClassId == null
                        ? "Select class first"
                        : selectedSectionId == null
                        ? "Select section first"
                        : isLoadingStudents
                        ? "Loading students..."
                        : students.isEmpty
                        ? "No students found"
                        : "Select Student",
                  ),

                  decoration: InputDecoration(
                    labelText: "Student",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  items: students
                      .map<DropdownMenuItem<int>>((student) {
                        final studentId = int.tryParse(
                          student['id'].toString(),
                        );

                        final displayName =
                            "${student['StudentName'] ?? ''} "
                            "S/D/O "
                            "${student['FatherName'] ?? ''}";

                        return DropdownMenuItem<int>(
                          value: studentId,
                          child: Text(
                            displayName,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        );
                      })
                      .where((item) => item.value != null)
                      .toList(),

                  onChanged: isLoadingStudents || students.isEmpty
                      ? null
                      : (value) {
                          setState(() {
                            selectedStudentId = value;
                          });
                        },

                  validator: (value) {
                    if (value == null) {
                      return "Please select a student";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // ================= DESCRIPTION =================
                TextFormField(
                  controller: descriptionController,
                  maxLines: 4,

                  decoration: InputDecoration(
                    labelText: "Complaint Description",
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Please enter complaint description";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // ================= SUBMIT =================
                SizedBox(
                  width: double.infinity,

                  child: ElevatedButton.icon(
                    onPressed: isSubmitting ? null : submitComplaint,

                    icon: isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send),

                    label: Text(isSubmitting ? "Submitting..." : "Submit"),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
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
