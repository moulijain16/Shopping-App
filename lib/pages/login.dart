import "package:firebase_auth/firebase_auth.dart";
import "package:flutter/material.dart";
import "package:shoppingapp/pages/bottomnav.dart";
import "package:shoppingapp/pages/home.dart";
import "package:shoppingapp/pages/signup.dart";
import "package:shoppingapp/services/user_session.dart";
import "package:shoppingapp/widget/support_widget.dart";
class LogIn extends StatefulWidget {
  const LogIn({super.key});

  @override
  State<LogIn> createState() => _LogInState();
}

class _LogInState extends State<LogIn> {
  String email="",password="";
  TextEditingController mailController=TextEditingController();
  TextEditingController passwordController=TextEditingController();

  final _formkey=GlobalKey<FormState>();
 userLogin() async {
  try {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Save name/email/image on the device so Home, Profile and Orders can load
    await UserSession.saveAfterLogin(email.trim());

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => BottomNav()),
    );

  } on FirebaseAuthException catch (e) {

    String message = "Login failed. Please try again.";

    if (e.code == "user-not-found") {
      message = "No user found for that email.";
    } 
    else if (e.code == "wrong-password") {
      message = "Wrong password provided.";
    } 
    else if (e.code == "invalid-credential") {
      message = "Invalid email or password.";
    } 
    else if (e.code == "invalid-email") {
      message = "Please enter a valid email.";
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.redAccent,
        content: Text(message),
      ),
    );
  }
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body:SingleChildScrollView(
        child: Container(
          margin:EdgeInsets.only(top:40.0,right:20.0,left:20.0,bottom:40.0),
          child:Form(
            key:_formkey,
            child: Column(
              crossAxisAlignment:CrossAxisAlignment.start,
              children:[
              Image.asset("images/login.png"),
              Center(
                child: Text("Sign In",style:
                AppWidget.semiboldTextFeildStyle(),),
              ),
              SizedBox(height:20.0),
              Text("Please enter the details below to\n                       continue",style:
              AppWidget.lightTextFeildStyle(),),
              SizedBox(height:40.0),
              Text("Email",style:
              AppWidget.semiboldTextFeildStyle(),),
              SizedBox(height:20.0),
              Container(
                padding:EdgeInsets.only(left:20.0),
                decoration:BoxDecoration(color:Color(0xFFF4F5F9),borderRadius:BorderRadius.circular(10)),
                child: TextFormField(
                  validator:(value){
                    if(value==null||value.isEmpty){
                      return 'Please Enter your Email';
                    }
                      return null;
                    
                  },
                  controller:mailController,
                 decoration:InputDecoration(border:InputBorder.none,hintText:"Email") 
                )
                ),
                SizedBox(height:20.0),
              Text("Password",style:
              AppWidget.semiboldTextFeildStyle(),),
              SizedBox(height:20.0),
              Container(
                padding:EdgeInsets.only(left:20.0),
                decoration:BoxDecoration(color:Color(0xFFF4F5F9),borderRadius:BorderRadius.circular(10)),
                child: TextFormField(
                  validator:(value){
                    if(value==null||value.isEmpty){
                      return 'Please Enter your Password';
                    }
                      return null;
                    
                  },
                  controller:passwordController,
                 decoration:InputDecoration(border:InputBorder.none,hintText:"Password") 
                )
                ),
                SizedBox(height:20.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text("Forgot Password",style:TextStyle(color:Colors.green,fontSize:18.0,fontWeight:FontWeight.w500)),
                  ],
                ),
                SizedBox(height:30.0),
                GestureDetector(
                  onTap:(){
                    if(_formkey.currentState!.validate()){
                      setState((){
                       email=mailController.text;
                       password=passwordController.text;
                      });
                       userLogin();
                    }
                   
                  },
                  child: Center(
                    child: Container(
                      width:MediaQuery.of(context).size.width/2,
                      padding: EdgeInsets.all(18),
                      decoration:BoxDecoration(color:Colors.green,borderRadius:BorderRadius.circular(10)),
                      child:Center(child: Text("LOGIN",style:TextStyle(color:Colors.white,fontSize:18.0,fontWeight:FontWeight.bold))),
                    ),
                  ),
                ),
                SizedBox(height:20.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                  Text("Don't have an account?",style:AppWidget.lightTextFeildStyle(),),
                   GestureDetector(
                   onTap:(){
                    Navigator.push(context,MaterialPageRoute(builder:(context)=>SignUp()));
                   },
                    child: Text("Sign Up",style:TextStyle(color:Colors.green,fontSize:18.0,fontWeight:FontWeight.w500))),
                ],)
              
            ]),
          )
        ),
      )
    );
  }
}