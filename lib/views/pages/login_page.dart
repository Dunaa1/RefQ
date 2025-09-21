import 'package:refq_app/data/notifier.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:email_validator/email_validator.dart';

import '../../auth_services.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  TextEditingController controllerEmail = TextEditingController();
  TextEditingController controllerPw = TextEditingController();
  String errorMessage = "";
  final _formKey = GlobalKey<FormState>();
  @override
  void dispose() {
    // TODO: implement dispose
    controllerEmail.dispose();
    controllerPw.dispose();
    super.dispose();
  }
  void login() async{
    try{
      await authService.value.signIn(email:controllerEmail.text,password:controllerPw.text);
    }
    on FirebaseAuthException catch(e){
      setState(() {
        errorMessage = e.message ?? 'There is an error';
      });
    }
  }
  void popPage(){
    Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text("Login",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 10,
                      fontSize: 50,
                      color: isDarkModeNotifier.value? Colors.white: Colors.black26,
                    ),
                  ),
                  SizedBox(
                    height: 50,
                  ),
                  TextFormField(
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter some text';
                      }
                      else if(!EmailValidator.validate(value)){
                        return 'The email is not valid';
                      }
                      return null;
                    },
                    controller: controllerEmail,
                    decoration: InputDecoration(
                      hintText: 'Email',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),

                      ),

                    ),
                  ),
                  SizedBox(
                    height: 20,
                  ),
                  TextFormField(
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter some text';
                      }
                      else if(value.length<8){
                        return "Please Input at least 8 characters";
                      }
                      return null;
                    },
                    controller: controllerPw,
                    decoration: InputDecoration(
                      hintText: 'Password',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),

                      ),

                    ),
                  ),
                  Text(
                      errorMessage
                  ),
                  SizedBox(
                    height: 100,
                  ),
                  FilledButton(onPressed: (){
                    if(_formKey.currentState!.validate()){
                      login();
                    }

                  },
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.teal,
                      minimumSize: Size(double.infinity, 40),
                    ),
                    child: Text("Login"),),

                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

