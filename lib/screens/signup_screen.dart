// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';

// class SignUpController extends GetxController {
//   final FirebaseAuth _auth = FirebaseAuth.instance;
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;

//   final emailController = TextEditingController();
//   final passwordController = TextEditingController();
//   final selectedRole = ''.obs; // Supervisor or Worker
//   final showSpinner = false.obs;

//   Future<void> signUp() async {
//     final email = emailController.text.trim();
//     final password = passwordController.text.trim();
//     final role = selectedRole.value;

//     if (email.isEmpty || password.isEmpty || role.isEmpty) {
//       Get.snackbar(
//         'Error',
//         'All fields including role are required.',
//         backgroundColor: Colors.red,
//         colorText: Colors.white,
//         snackPosition: SnackPosition.BOTTOM,
//       );
//       return;
//     }

//     if (password.length < 6) {
//       Get.snackbar(
//         'Weak Password',
//         'Password must be at least 6 characters.',
//         backgroundColor: Colors.red,
//         colorText: Colors.white,
//         snackPosition: SnackPosition.BOTTOM,
//       );
//       return;
//     }

//     showSpinner.value = true;

//     try {
//       final UserCredential newUser = await _auth.createUserWithEmailAndPassword(
//         email: email,
//         password: password,
//       );

//       if (newUser.user != null) {
//         // Store user info + role in Firestore
//         await _firestore.collection('users').doc(newUser.user!.uid).set({
//           'email': email,
//           'role': role,
//           'createdAt': FieldValue.serverTimestamp(),
//         });

//         Get.snackbar(
//           'Success',
//           'Account created successfully!',
//           backgroundColor: Colors.green,
//           colorText: Colors.white,
//           snackPosition: SnackPosition.BOTTOM,
//         );

//         // Navigate to login screen after success
//         Get.offAllNamed('/loginScreen');
//       }
//     } on FirebaseAuthException catch (e) {
//       String message = 'An error occurred';
//       if (e.code == 'email-already-in-use') {
//         message = 'Email is already registered';
//       } else if (e.code == 'invalid-email') {
//         message = 'Invalid email format';
//       } else if (e.code == 'weak-password') {
//         message = 'Password is too weak';
//       }

//       Get.snackbar(
//         'Sign-Up Failed',
//         message,
//         backgroundColor: Colors.red,
//         colorText: Colors.white,
//         snackPosition: SnackPosition.BOTTOM,
//       );
//     } finally {
//       showSpinner.value = false;
//     }
//   }

//   @override
//   void onClose() {
//     emailController.dispose();
//     passwordController.dispose();
//     super.onClose();
//   }
// }

// class SignUpScreen extends StatelessWidget {
//   const SignUpScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     final SignUpController controller = Get.put(SignUpController());

//     return Scaffold(
//       body: SingleChildScrollView(
//         child: Column(
//           children: [
//             Container(
//               height: MediaQuery.of(context).size.height * 0.3,
//               width: double.infinity,
//               color: Colors.purple,
//               child: const Center(
//                 child: Text(
//                   'Sign Up',
//                   style: TextStyle(
//                     fontSize: 32.0,
//                     color: Colors.white,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ),
//             Padding(
//               padding: const EdgeInsets.all(16.0),
//               child: Column(
//                 children: [
//                   TextField(
//                     controller: controller.emailController,
//                     keyboardType: TextInputType.emailAddress,
//                     decoration: const InputDecoration(
//                       labelText: 'Enter Email',
//                       border: OutlineInputBorder(),
//                     ),
//                   ),
//                   const SizedBox(height: 10.0),
//                   TextField(
//                     controller: controller.passwordController,
//                     obscureText: true,
//                     decoration: const InputDecoration(
//                       labelText: 'Enter Password',
//                       border: OutlineInputBorder(),
//                     ),
//                   ),
//                   const SizedBox(height: 10.0),
//                   Obx(() => DropdownButtonFormField<String>(
//                         initialValue: controller.selectedRole.value.isEmpty
//                             ? null
//                             : controller.selectedRole.value,
//                         decoration: const InputDecoration(
//                           labelText: 'Select Role',
//                           border: OutlineInputBorder(),
//                         ),
//                         items: const [
//                           DropdownMenuItem(
//                               value: 'Supervisor', child: Text('Supervisor')),
//                           DropdownMenuItem(
//                               value: 'Worker', child: Text('Worker')),
//                         ],
//                         onChanged: (value) {
//                           controller.selectedRole.value = value ?? '';
//                         },
//                       )),
//                   const SizedBox(height: 20.0),
//                   Obx(() => ElevatedButton(
//                         onPressed: controller.showSpinner.value
//                             ? null
//                             : controller.signUp,
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: Colors.purple,
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 50.0, vertical: 15.0),
//                         ),
//                         child: controller.showSpinner.value
//                             ? const CircularProgressIndicator(
//                                 color: Colors.white,
//                               )
//                             : const Text(
//                                 'Sign Up',
//                                 style: TextStyle(
//                                     fontSize: 18.0, color: Colors.white),
//                               ),
//                       )),
//                   const SizedBox(height: 10),
//                   GestureDetector(
//                     onTap: () => Get.toNamed('/loginScreen'),
//                     child: const Text(
//                       'Already registered? Login',
//                       style: TextStyle(color: Colors.grey),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
