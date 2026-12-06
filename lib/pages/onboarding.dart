import "package:flutter/material.dart";
import "package:shoppingapp/widget/category_data.dart";

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffecefe8),
      body: Container(
        child: Container(
          margin:EdgeInsets.only(top: 50.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
  // Women's fashion hero (icon-based until a brand photo is added)
  Container(
    height: 340,
    width: double.infinity,
    margin: EdgeInsets.symmetric(horizontal: 20.0),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [AppColors.blush, Color(0xFFF7E1EC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Icon(Icons.woman_rounded, size: 220, color: AppColors.fashion),
  ),
  SizedBox(height: 30.0),
  Padding(padding: EdgeInsetsGeometry.only(left:20.0),
   child:Text(
      "Discover\nYour Style,\nEvery Day",
      style: TextStyle(
        color: Colors.black,
        fontSize: 40,
        fontWeight: FontWeight.bold,
      ),
    ),
  ),
  SizedBox(height:20.0),
  Row(
    mainAxisAlignment:MainAxisAlignment.end,
    children:[
       Container(
    margin:EdgeInsets.only(right:20.0),
    padding:EdgeInsets.all(30),
    decoration:BoxDecoration(
      color: Colors.black,
      shape:BoxShape.circle,
    ),
    child:Text("Next",
      style: TextStyle(
        color: Colors.white,
        fontSize: 20.0,
        fontWeight: FontWeight.bold,
      ),
   )
       )
 ],

          
          ),
            ]
        ),
  
      ),
      )
    );
  }
}