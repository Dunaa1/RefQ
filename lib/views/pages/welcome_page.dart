import 'package:refq_app/views/pages/Adoption_page.dart';
import 'package:refq_app/views/pages/login_page.dart';
import 'package:refq_app/views/pages/register_page.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center ,
              children: [
                Image.asset("assets/images/welcome.png"),
                FittedBox(
                  child: Text("RefQ",
                    style: TextStyle(fontSize:50, fontWeight:FontWeight.bold,fontStyle: FontStyle.italic, ),
                  ),
                ),
                SizedBox(
                  height:20,
                ),
                FilledButton(onPressed: (){
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return RegisterPage();
                    },));
                },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    minimumSize: Size(double.infinity, 40),
                  ),
                  child: Text("Get started"),),
                OutlinedButton(onPressed: (
                    ){
                  Navigator.pushReplacement(context, MaterialPageRoute(
                    builder: (context) {
                      return LoginPage();
                    },));
                },
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size(double.infinity, 40),
                  ),
                  child: Text("Login"),),

              ],
            ),
          ),
        ),
      ),
    );
  }
}
