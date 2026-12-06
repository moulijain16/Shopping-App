import "package:flutter/material.dart";
import "package:shoppingapp/Admin/add_offer.dart";
import "package:shoppingapp/Admin/add_product.dart";
import "package:shoppingapp/Admin/all_orders.dart";
import "package:shoppingapp/widget/support_widget.dart";
class HomeAdmin extends StatefulWidget {
  const HomeAdmin({super.key});

  @override
  State<HomeAdmin> createState() => _HomeAdminState();
}

class _HomeAdminState extends State<HomeAdmin> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
       backgroundColor: Color(0xfff2f2f2),
      appBar: AppBar(
        backgroundColor: Color(0xfff2f2f2),
        centerTitle: true,
        title: Text(
          "Home Admin",
          style: AppWidget.boldTextFeildStyle(),
        ),
      ),
      body:Container(
        margin:EdgeInsets.only(left:20.0,right:20.0),
        child:Column(
        children:[
          SizedBox(height:50.0),
          GestureDetector(
            onTap:(){
              Navigator.push(context,MaterialPageRoute(builder: (context)=> AddProduct()));
            },
            child: Material(
              elevation: 3.0,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: EdgeInsets.only(top:10.0,bottom:10.0),
                width:MediaQuery.of(context).size.width,
              decoration:BoxDecoration(color:Colors.white,borderRadius: BorderRadius.circular(10)),
              child:Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:[
                  Icon(Icons.add,size:20.0),
                  SizedBox(width:60.0),
                  Text("Add Product",style:AppWidget.boldTextFeildStyle()),
                ]
              )
            )
                      ),
          ),
                    SizedBox(height:40.0),
          GestureDetector(
            onTap:(){
              Navigator.push(context,MaterialPageRoute(builder: (context)=> AddOffer()));
            },
            child: Material(
              elevation: 3.0,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: EdgeInsets.only(top:10.0,bottom:10.0),
                width:MediaQuery.of(context).size.width,
              decoration:BoxDecoration(color:Colors.white,borderRadius: BorderRadius.circular(10)),
              child:Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:[
                  Icon(Icons.local_offer_outlined,size:20.0),
                  SizedBox(width:60.0),
                  Text("Add Offer",style:AppWidget.boldTextFeildStyle()),
                ]
              )
            )
                      ),
          ),
                    SizedBox(height:40.0),
          GestureDetector(
            onTap:(){
               Navigator.push(context,MaterialPageRoute(builder: (context)=> AllOrders()));
            },
            child: Material(
              elevation: 3.0,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: EdgeInsets.only(top:10.0,bottom:10.0),
                width:MediaQuery.of(context).size.width,
              decoration:BoxDecoration(color:Colors.white,borderRadius: BorderRadius.circular(10)),
              child:Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:[
                  Icon(Icons.shopping_bag_outlined,size:20.0),
                  SizedBox(width:60.0),
                  Text("All orders",style:AppWidget.boldTextFeildStyle()),
                ]
              )
            )
                      ),
          ),
          
        ]
      ))
    );
  }
}