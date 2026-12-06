import "package:firebase_auth/firebase_auth.dart";
import "package:firebase_storage/firebase_storage.dart";
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import "package:flutter/material.dart";
import "package:random_string/random_string.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/widget/category_data.dart";
import "package:shoppingapp/widget/support_widget.dart";

import 'package:image_picker/image_picker.dart';
class AddProduct extends StatefulWidget {
  const AddProduct({super.key});

  @override
  State<AddProduct> createState() => _AddProductState();
}

class _AddProductState extends State<AddProduct> {
  final ImagePicker _picker=ImagePicker();
  Uint8List? selectedImage;
  TextEditingController namecontroller=new TextEditingController();
  TextEditingController pricecontroller=new TextEditingController();
  TextEditingController detailcontroller=new TextEditingController();
  // Future getImage()async{
  //   var image=await _picker.pickImage(source:ImageSource.gallery);
  //   selectedImage=File(image!.path);
  //   setState(() {
      
  //   });
  // }



  Future getImage() async {
  var image = await _picker.pickImage(
    source: ImageSource.gallery,
  );

  if (image != null) {
    selectedImage = await image.readAsBytes();
    setState(() {});
  }
}



   
uploadItem() async {
  if (selectedImage != null &&
      namecontroller.text.isNotEmpty &&
      value != null) {

    String addId = randomAlphaNumeric(10);

    var uri = Uri.parse(
      "https://api.cloudinary.com/v1_1/r6gnz2pv/image/upload"
    );

    var request = http.MultipartRequest("POST", uri);
    request.fields["upload_preset"] = "shoppingapp_unsigned";

    request.files.add(
      http.MultipartFile.fromBytes(
        "file",
        selectedImage!,
        filename: "$addId.jpg",
      ),
    );

    var response = await request.send();
    var responseData = await response.stream.bytesToString();
    var data = jsonDecode(responseData);

    if (response.statusCode == 200) {
      var downloadUrl = data["secure_url"];

String firstletter=namecontroller.text.substring(0,1).toUpperCase();


      Map<String, dynamic> addProduct = {
        "Name": namecontroller.text,
        "Image": downloadUrl,
        "Searchkey":firstletter,
        "UpdatedName":namecontroller.text.toUpperCase(),
        "Price":pricecontroller.text,
        "Detail":detailcontroller.text,
      };

      await DatabaseMethods().addProduct(addProduct, value!).then((value)async{
        await DatabaseMethods().addAllProducts(addProduct);
      });

      setState(() {
        selectedImage = null;
        namecontroller.clear();
         pricecontroller.clear();
        detailcontroller.clear();
        value = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green,
          content: Text(
            "Product has been Uploaded Successfully!!!",
            style: TextStyle(fontSize: 20.0),
          ),
        ),
      );
    } else {
      print("Cloudinary Error: $responseData");
    }
  }
}

   String? value;
  // Clothing categories (shared with the home page); each maps to a Firestore collection
  final List<String>categoryitem=productCategoryNames;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:AppBar(
        leading:GestureDetector(
          onTap: (){
            Navigator.pop(context);
          },
          child: Icon(Icons.arrow_back_ios_new_outlined)),
        title:Center(
          child: Text(
            "Add Product",
            style:AppWidget.semiboldTextFeildStyle()
            ),
        )),
      body:SingleChildScrollView(
        child: Container(
          margin:EdgeInsets.only(left:20.0,top:20.0,right:20.0,bottom:20.0),
          child:Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
        Text("Upload the Product Image",style:AppWidget.lightTextFeildStyle()),
        SizedBox(height: 20.0,),
        selectedImage==null?GestureDetector(
          onTap:(){
            getImage();
          },
          child: Center(
            child: Container(
        height:150,
        width:150,
        decoration:BoxDecoration(
          border:Border.all(color:Colors.black,width:1.5),borderRadius: BorderRadius.circular(20),
        ),
        child:Icon(Icons.camera_alt_outlined)
            ),
          ),
        ):Center(
          child: Material(
            elevation:4.0,
            borderRadius: BorderRadius.circular(20),
            child: Container(
          height:150,
          width:150,
          decoration:BoxDecoration(
            border:Border.all(color:Colors.black,width:1.5),borderRadius: BorderRadius.circular(20),
          ),
          child:ClipRRect( 
          borderRadius: BorderRadius.circular(20),
          child:Image.memory(selectedImage!,fit:BoxFit.cover)),
             
          )
        ),
          ),
        
          
        SizedBox(height:20.0),
        Text("Product Name",style:AppWidget.lightTextFeildStyle()),
        SizedBox(height:20.0),
        
        Container(
          padding: EdgeInsets.symmetric(horizontal: 20.0),
          width:MediaQuery.of(context).size.width,
          decoration:BoxDecoration(color:Color(0xFFececf8),borderRadius:BorderRadius.circular(20)),
          child:TextField(
            controller:namecontroller,
            decoration: InputDecoration(border:InputBorder.none),
          )
        ),
        SizedBox(height:20.0),
        Text("Product Price",style:AppWidget.lightTextFeildStyle()),
        SizedBox(height:20.0),
        
        Container(
          padding: EdgeInsets.symmetric(horizontal: 20.0),
          width:MediaQuery.of(context).size.width,
          decoration:BoxDecoration(color:Color(0xFFececf8),borderRadius:BorderRadius.circular(20)),
          child:TextField(
            controller:pricecontroller,
            decoration: InputDecoration(border:InputBorder.none),
          )
        ),
          SizedBox(height:20.0),
        Text("Product Detail",style:AppWidget.lightTextFeildStyle()),
        SizedBox(height:20.0),
        
        Container(
          padding: EdgeInsets.symmetric(horizontal: 20.0),
          width:MediaQuery.of(context).size.width,
          decoration:BoxDecoration(color:Color(0xFFececf8),borderRadius:BorderRadius.circular(20)),
          child:TextField(
            maxLines:6,
            controller:detailcontroller,
            decoration: InputDecoration(border:InputBorder.none),
          )
        ),
          
        SizedBox(height:20.0),
        Text("Product Category",style:AppWidget.lightTextFeildStyle()),
        SizedBox(height:20.0),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.0),
          width: MediaQuery.of(context).size.width,
          decoration: BoxDecoration(
            color: Color(0xFFececf8),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
        items: categoryitem.map((item) {
          final cat = shopCategories.firstWhere((c) => c.name == item);
          return DropdownMenuItem<String>(
            value: item,
            child: Row(
              children: [
                Icon(cat.icon, color: AppColors.fashion),
                SizedBox(width: 10),
                Text(
                  item,
                  style: AppWidget.semiboldTextFeildStyle(),
                ),
              ],
            ),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            this.value = value;
          });
        },
        dropdownColor: Colors.white,
        hint:Text("Select Category"),
        iconSize:36,
        icon:Icon(Icons.arrow_drop_down,color:Colors.black),
        value:value,
            ),
          ),
        ),
        SizedBox(height:30.0),
        Center(child: ElevatedButton(onPressed: (){
          uploadItem();
        }, child: Text("Add Product",style:TextStyle(fontSize:22.0)))),
            
            ],
        ),
        ),
      ),
      );
    
  }
}