import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AllUsersPage extends StatelessWidget {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AllUsersPage({super.key});

  /// 🗑️ Delete a user from Firestore
  Future<void> _deleteUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).delete();
      Get.snackbar(
        'Deleted',
        'User deleted successfully',
        // ignore: deprecated_member_use
        backgroundColor: Colors.redAccent.withOpacity(0.7),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to delete user: $e',
        // ignore: deprecated_member_use
        backgroundColor: Colors.red.withOpacity(0.7),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  /// ➕ Add new user with email & password
  void _showAddUserDialog(BuildContext context) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = 'Worker';

    Get.defaultDialog(
      title: 'Add New User',
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: selectedRole,
              decoration: const InputDecoration(labelText: 'Role'),
              items: const [
                DropdownMenuItem(
                    value: 'Supervisor', child: Text('Supervisor')),
                DropdownMenuItem(value: 'Worker', child: Text('Worker')),
              ],
              onChanged: (value) => selectedRole = value!,
            ),
          ],
        ),
      ),
      confirm: ElevatedButton(
        onPressed: () async {
          final name = nameController.text.trim();
          final email = emailController.text.trim();
          final password = passwordController.text.trim();

          if (name.isEmpty || email.isEmpty || password.isEmpty) {
            Get.snackbar(
              'Error',
              'Please fill all fields',
              backgroundColor: Colors.redAccent.withOpacity(0.7),
              colorText: Colors.white,
            );
            return;
          }

          try {
            // 🔑 Create user in Firebase Auth
            UserCredential userCredential =
                await _auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );

            // ✅ Save user in Firestore
            await _firestore
                .collection('users')
                .doc(userCredential.user!.uid)
                .set({
              'name': name,
              'email': email,
              'role': selectedRole,
            });

            Get.back();
            Get.snackbar(
              'Success',
              'User added successfully',
              backgroundColor: Colors.green.withOpacity(0.7),
              colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM,
            );
          } catch (e) {
            Get.snackbar(
              'Error',
              'Failed to add user: $e',
              backgroundColor: Colors.redAccent.withOpacity(0.7),
              colorText: Colors.white,
            );
          }
        },
        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
        child: const Text('Add'),
      ),
      cancel: OutlinedButton(
        onPressed: () => Get.back(),
        child: const Text('Cancel'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        centerTitle: true,
        backgroundColor: Colors.green,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () {
            // Navigate back or to a specific page
            // Using GetX:
            Get.back();
            // Or using Navigator:
            // Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              // Navigate using the registered route name
              Get.offAllNamed('/login'); // <-- must match getPages

              Get.snackbar(
                'Logged Out',
                'You have successfully logged out.',
                backgroundColor: Colors.green.withOpacity(0.7),
                colorText: Colors.white,
                snackPosition: SnackPosition.BOTTOM,
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: () => _showAddUserDialog(context),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // 📊 Analytics buttons row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            color: Colors.green.withOpacity(0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildAnalyticsButton(
                  icon: Icons.analytics,
                  label: 'View Analytics',
                  onTap: () => Get.toNamed('/AnalyticsPage1'),
                ),
              ],
            ),
          ),

          // 🔽 Users list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No users found',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  );
                }

                final users = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final userId = user.id;
                    final userData =
                        Map<String, dynamic>.from(user.data() as Map);

                    final name = userData['name'] ?? 'No name';
                    final email = userData['email'] ?? 'No email';
                    final role = userData['role'] ?? 'Worker';

                    Color roleColor;
                    switch (role.toLowerCase()) {
                      case 'supervisor':
                        roleColor = Colors.orangeAccent;
                        break;
                      default:
                        roleColor = Colors.blueAccent;
                    }

                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 3,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: roleColor,
                          child: const Icon(Icons.person, color: Colors.white),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(email),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.badge,
                                    size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(
                                  'Role: $role',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: roleColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon:
                              const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () {
                            Get.defaultDialog(
                              title: 'Delete User',
                              middleText:
                                  'Are you sure you want to delete this user?',
                              confirm: ElevatedButton(
                                onPressed: () {
                                  _deleteUser(userId);
                                  Get.back();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent,
                                ),
                                child: const Text('Delete'),
                              ),
                              cancel: OutlinedButton(
                                onPressed: () => Get.back(),
                                child: const Text('Cancel'),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 🧩 Helper widget for analytics buttons
  Widget _buildAnalyticsButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: Colors.green,
            radius: 24,
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.black)),
        ],
      ),
    );
  }
}
