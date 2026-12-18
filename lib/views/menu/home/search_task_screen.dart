import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:todolistapp/common/commoncolor.dart';
import 'package:todolistapp/common/routes.dart';
import 'package:todolistapp/models/todo.dart';
import 'package:todolistapp/services/firestore/todo/todo_services.dart';
import 'package:todolistapp/views/menu/todo/completed_task_detail.dart';
import 'package:todolistapp/views/menu/todo/progress_task_detail.dart';

class SearchTaskScreen extends StatefulWidget {
  const SearchTaskScreen({super.key});

  @override
  State<SearchTaskScreen> createState() => _SearchTaskScreenState();
}

class _SearchTaskScreenState extends State<SearchTaskScreen> {
  final todo = TodoServices();
  Box searchBox = Hive.box("search_box");
  bool isGrid = false;
  String _key = "search";
  int _maxLength = 10;
  final _searchController = TextEditingController();
  String? searchQuery;
  Future<void> saveSearchTerm(String term) async{
    final query = term.trim();
    if(query.isEmpty) return;
    List<String> currentRecents = getRecentSearches();
    currentRecents.remove(query);
    currentRecents.insert(0, query);
    if (currentRecents.length > _maxLength){
      currentRecents = currentRecents.sublist(0, _maxLength);
    }
    await searchBox.put(_key, currentRecents);
  }
  Future<void> removeSearchTerm(String term) async{
    List<String> currentRecents = getRecentSearches();
    currentRecents.remove(term);
    await searchBox.put(_key, currentRecents);
  }
  List<String> getRecentSearches(){
    List<dynamic>? list = searchBox.get(_key);
    if (list == null) return [];
    return List<String>.from(list);
  }
  ValueListenable<Box> get listenable => searchBox.listenable();
  void onSubmit(String query) async{
    if(query.trim().isEmpty) return;
    await saveSearchTerm(query);
    _searchController.clear();
  }
  Future<void> clearHistory() async => await searchBox.delete(_key);
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Commoncolor.black,
          foregroundColor: Commoncolor.white,
          leading: Padding(
            padding: EdgeInsets.all(8),
            child: IconButton(
              onPressed: () => pop(context), 
              icon: Icon(Icons.arrow_back, size: 20)
            ),
          ),
          title: Text("Search"),
          centerTitle: true,
          actions: [
            Visibility(
              child: IconButton(
                onPressed: () {
                  setState(() {
                    isGrid = !isGrid;
                  });
                },
                icon: Icon(
                  isGrid ? Icons.grid_3x3 : Icons.list,
                  size: 20,
                ),
              ),
            )
          ],
        ),
        backgroundColor: Commoncolor.black,
        body: Column(
          children: [
            TextFormField(
              controller: _searchController,
              keyboardType: TextInputType.text,
              maxLength: 1000,
              decoration: InputDecoration(
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(33),
                  borderSide: BorderSide(color: Commoncolor.white)
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(33),
                  borderSide: BorderSide(color: Commoncolor.white)
                ),
                prefixIcon: Container(
                  alignment: Alignment.center,
                  width: 20,
                  height: 20,
                  child: Icon(Icons.search, color: Commoncolor.grey),
                ),
                hintText: "Search your tasks",
                hintStyle: TextStyle(
                  color: Commoncolor.grey,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w400
                ),
                suffixIcon: Visibility(
                  visible: _searchController.text.isNotEmpty,
                  child: IconButton(
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        searchQuery = "";
                      });
                    }, 
                    icon: Icon(Icons.clear, size: 20, color: Commoncolor.grey)
                  ),
                )
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              onFieldSubmitted: (value) async{
                await saveSearchTerm(value);
                setState(() {
                  searchQuery = value;
                });
              },
            ),
            Expanded(
              child: _searchController.text.isEmpty ? ValueListenableBuilder(
                valueListenable: listenable, 
                builder: (context, box, child) {
                  final recentSearches = getRecentSearches();
                  if (recentSearches.isEmpty) return SizedBox();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Recent searches",
                              style: TextStyle(
                                color: Commoncolor.white,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold
                              ),
                            ),
                            IconButton(
                              onPressed: () => clearHistory(), 
                              icon: Icon(Icons.delete, size: 20, color: Commoncolor.white)
                            )
                          ],
                        ),
                      )
                    ],
                  );
                }
              ) : StreamBuilder(
                stream: todo.getAllTask(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.hasError) {
                    return Center(
                      child: Column(
                        children: [
                          Icon(Icons.error, size: 20, color: Commoncolor.white),
                          SizedBox(height: 10),
                          Text(
                            "No data",
                            style: TextStyle(
                              color: Commoncolor.white,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  } else if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(color: Commoncolor.white),
                    );
                  } else {
                    List<TodoModel> todos = snapshot.data!;
                    final filteredTodos = todos.where((todo) {
                      final titleLower = todo.title.toLowerCase();
                      final descriptionLower = todo.description.toLowerCase();
                      final searchLower = searchQuery!.toLowerCase();
                      return titleLower.contains(searchLower) || descriptionLower.contains(searchLower);
                    }).toList();
                    return isGrid ? todoGrid(filteredTodos) : todoList(filteredTodos);
                  }
                },
              ),
            )
          ],
        ),
      ),
    );
  }
  Widget todoGrid(List<TodoModel> todos){
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.0,
        mainAxisSpacing: 10.0,
        crossAxisSpacing: 10.0,
      ),
      itemCount: todos.length, 
      itemBuilder: (context, index) {
        TodoModel todo = todos[index];
        return GestureDetector(
          onTap: () => push(context, 
            todo.status == "Completed" ? CompletedTaskDetail(todo: todo) : ProgressTaskDetail(todo: todo)),
          child: Container(
            decoration: BoxDecoration(
              color: todo.status == "Completed" ? Commoncolor.green : Commoncolor.yellow,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: Commoncolor.white),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  todo.title,
                  style: TextStyle(
                    fontSize: 18.sp,
                    color: Commoncolor.white,
                    fontWeight: FontWeight.w800,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  todo.description,
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: Commoncolor.white,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  Widget todoList(List<TodoModel> todos){
    return ListView.builder(
      itemCount: todos.length,
      itemBuilder: (context, index) {
        TodoModel todo = todos[index];
        return GestureDetector(
          onTap: () => push(context, 
            todo.status == "Completed" ? CompletedTaskDetail(todo: todo) : ProgressTaskDetail(todo: todo)),
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 16.r, vertical: 8.r),
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: todo.status == "Completed" ? Commoncolor.green : Commoncolor.yellow,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: Commoncolor.white),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  todo.title,
                  style: TextStyle(
                    fontSize: 18.sp,
                    color: Commoncolor.white,
                    fontWeight: FontWeight.w800,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  todo.description,
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: Commoncolor.white,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  DateFormat('dd/MM/yyyy').format(todo.startDate),
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: Commoncolor.white,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}