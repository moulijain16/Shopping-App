import "package:cloud_firestore/cloud_firestore.dart";
import "package:flutter/material.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/widget/support_widget.dart";
import "package:shoppingapp/widget/category_data.dart";
import "package:shoppingapp/widget/product_card.dart";
class CategoryProduct extends StatefulWidget {
  String category;
  CategoryProduct({required this.category});

  @override
  State<CategoryProduct> createState() => _CategoryProductState();
}

class _CategoryProductState extends State<CategoryProduct> {
  Stream? CategoryStream;
 
  getontheload(){
   CategoryStream= DatabaseMethods().getProducts(widget.category);
   setState(() {
     
   });
  }
  @override
void initState() {
   getontheload();
  super.initState();
 
}
  
  Widget allProducts(){
    return StreamBuilder(stream:CategoryStream,builder: (context,AsyncSnapshot snapshot){
      if(!snapshot.hasData){
        return Center(child:CircularProgressIndicator(color:AppColors.accent));
      }
      if(snapshot.data.docs.isEmpty){
        return Center(child:Text("No products in ${widget.category} yet"));
      }
      return GridView.builder(
      padding:EdgeInsets.only(top:10.0,bottom:20.0),
      gridDelegate: productGridDelegate,itemCount:snapshot.data.docs.length, itemBuilder:(context,index){
        DocumentSnapshot ds=snapshot.data.docs[index];
        return ProductCard(product: ds.data() as Map<String,dynamic>);
      });
    });
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xfff2f2f2),
      appBar:AppBar(backgroundColor: Color(0xfff2f2f2),centerTitle:true,title:Text(widget.category,style:AppWidget.semiboldTextFeildStyle())),
      body:Container(
        margin:EdgeInsets.only(left:20.0,right:20.0),
        child:Column(
          children:[
           Expanded(child: allProducts())
          ]
        )
      )



    );
  }
}