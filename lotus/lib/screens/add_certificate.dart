import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'certificate_model.dart';

class AddCertificatePage extends StatefulWidget {
  const AddCertificatePage({super.key});

  @override
  State<AddCertificatePage> createState() =>
      _AddCertificatePageState();
}

class _AddCertificatePageState
    extends State<AddCertificatePage> {
  final titleController = TextEditingController();
  final issuerController = TextEditingController();
  final descriptionController = TextEditingController();
  final dateController = TextEditingController();
  final categoryController = TextEditingController();

  String selectedFile = '';

  String _getMonthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  Future<void> _selectDate() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFF4F46E5),
              onPrimary: Colors.white,
              onSurface: isDark ? Colors.white : Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        dateController.text = "${picked.day} ${_getMonthName(picked.month)} ${picked.year}";
      });
    }
  }

  bool _validate() {
    return titleController.text.trim().isNotEmpty &&
        issuerController.text.trim().isNotEmpty &&
        dateController.text.trim().isNotEmpty &&
        categoryController.text.trim().isNotEmpty &&
        selectedFile.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    // Rebuild whenever any controller changes
    titleController.addListener(() => setState(() {}));
    issuerController.addListener(() => setState(() {}));
    dateController.addListener(() => setState(() {}));
    categoryController.addListener(() => setState(() {}));
  }

  Widget buildField(
      String hint,
      TextEditingController controller, {
        int maxLines = 1,
        bool readOnly = false,
        VoidCallback? onTap,
      }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color fieldColor = isDark ? const Color(0xFF1E293B) : Colors.white;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: TextField(
        controller: controller,
        maxLines: maxLines,
        readOnly: readOnly,
        onTap: onTap,
        style: TextStyle(color: textColor),

        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey),

          filled: true,
          fillColor: fieldColor,

          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 18,
          ),

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = Theme.of(context).scaffoldBackgroundColor;
    final Color cardColor = Theme.of(context).cardColor;
    final Color textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: bgColor,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Add Achievement",
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            GestureDetector(
              onTap: () async {
                FilePickerResult? result =
                await FilePicker.platform.pickFiles(
                  type: FileType.image,
                );

                if (result != null) {
                  setState(() {
                    selectedFile =
                        result.files.single.path ?? '';
                  });
                }
              },

                child: Container(
                  width: double.infinity,
                  height: 200,

                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(28),
                  ),

                  child: selectedFile.isEmpty
                      ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.upload_file_rounded,
                        size: 55,
                        color: Color(0xFF4F46E5),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        "Upload Certificate",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ],
                  )
                      : Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.file(
                          File(selectedFile),
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(Icons.broken_image, color: Colors.red, size: 40),
                            );
                          },
                        ),
                      ),
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF334155) : Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit,
                            size: 20,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              buildField("Achievement Title *", titleController),

              buildField("Issuer / Organization *", issuerController),

              buildField(
                "Date *",
                dateController,
                readOnly: true,
                onTap: _selectDate,
              ),

              buildField("Category *", categoryController),

              buildField(
                "Description (Optional)",
                descriptionController,
                maxLines: 4,
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 58,

                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    disabledBackgroundColor: isDark ? Colors.white12 : Colors.grey.shade300,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),

                  onPressed: _validate() ? () {
                    final achievement = Achievement(
                      title: titleController.text,
                      issuer: issuerController.text,
                      description: descriptionController.text.isEmpty
                          ? "No description provided"
                          : descriptionController.text,
                      date: dateController.text,
                      category: categoryController.text,
                      filePath: selectedFile,
                    );

                    Navigator.pop(context, achievement);
                  } : null,

                  child: const Text(
                    "Save Achievement",

                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
