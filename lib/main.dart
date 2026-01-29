import 'package:flutter/material.dart';

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Home(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

int counter = 0;

class _HomeState extends State<Home> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromRGBO(250, 255, 255, 1),
      // appBar: AppBar(
      //   backgroundColor: const Color.fromRGBO(250, 255, 255, 1),
      // ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(0,kToolbarHeight, 0, 0),
        child: InkWell(
          onTap: () {
            setState(() {
              counter++;
            });
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 20),
              Center(
                  child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "The Current Value Is :",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6A9C89),
                    ),
                  ),
                  Text(
                    '$counter',
                    style: TextStyle(
                      fontSize: counter < 100
                          ? 300
                          : counter > 999
                              ? 150
                              : 210,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF16423C),
                    ),
                  ),
                ],
              )),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        counter = 0;
                      });
                    },
                    child: Container(
                      height: 140,
                      width: 130,
                      decoration: BoxDecoration(
                          color: const Color(0xFF6A9C89),
                          borderRadius: BorderRadius.circular(20)),
                      child: const Icon(Icons.refresh_outlined,
                          size: 50, color: Colors.white70),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (counter > 0) counter--;
                      });
                    },
                    child: Container(
                      height: 140,
                      width: 130,
                      decoration: BoxDecoration(
                          color: const Color(0xFF6A9C89),
                          borderRadius: BorderRadius.circular(20)),
                      child: const Icon(
                        Icons.exposure_minus_1,
                        size: 50,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        counter++;
                      });
                    },
                    child: Container(
                      height: 140,
                      width: 130,
                      decoration: BoxDecoration(
                          color: const Color(0xFF6A9C89),
                          borderRadius: BorderRadius.circular(20)),
                      child: const Icon(
                        Icons.add,
                        size: 50,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
