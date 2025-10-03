import 'package:near_link/ui/screens/connect/connect_view.dart';
import 'package:near_link/ui/screens/splash/splash_view.dart';
import 'package:stacked/stacked_annotations.dart';
import '../ui/screens/chat/chat_view.dart';
import '../ui/screens/home/home_view.dart';


@StackedApp(
  routes: [
    MaterialRoute(page: HomeView,),
    MaterialRoute(page: ChatView),
    MaterialRoute(page: ConnectView),
    MaterialRoute(page: SplashView, initial: true),
    // MaterialRoute(page: CallView),
  ],

)
class AppSetup {}
