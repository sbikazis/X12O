import 'package:flutter/material.dart';
import '../app.dart';
import '../l10n/translations.dart';
import '../game/match_repository.dart';
import 'game_screen.dart';

class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({super.key});
  @override State<DailyChallengeScreen> createState()=>_DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  late Future<DailyChallenge> _challenge;
  @override void initState(){super.initState();_refresh();}
  void _refresh()=>_challenge=MatchRepository.dailyChallenge();
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(x12oText(context, 'DAILY MISSION'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w900,letterSpacing:1.5))),
    body:FutureBuilder<DailyChallenge>(future:_challenge,builder:(context,snapshot){
      if(snapshot.connectionState==ConnectionState.waiting)return Center(child:CircularProgressIndicator());
      final challenge=snapshot.data;
      if(challenge==null)return Center(child:Text(x12oText(context, 'Challenge unavailable')));
      return ListView(padding:EdgeInsets.all(20),children:[
        Container(padding:EdgeInsets.all(22),decoration:BoxDecoration(
          borderRadius:BorderRadius.circular(23),
          gradient:LinearGradient(colors:[Color(0xFF3B304B),Palette.panel],begin:Alignment.topLeft,end:Alignment.bottomRight),
          border:Border.all(color:Palette.gold.withValues(alpha:.3))),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[Icon(Icons.bolt_rounded,color:Palette.gold,size:22),SizedBox(width:8),Text(x12oText(context, 'TODAY ONLY'),style:TextStyle(color:Palette.gold,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.5)),Spacer(),Text(challenge.dateKey,style:TextStyle(color:Palette.muted,fontSize:10))]),
            SizedBox(height:24),
            Text(x12oText(context, 'CLAIM THE BOARD'),style:TextStyle(fontSize:24,fontWeight:FontWeight.w900,letterSpacing:-.5)),
            SizedBox(height:8),
            Text(x12oText(context, 'Score at least {target} points as X in a completed match today.').replaceAll('{target}', challenge.targetScore.toString()),style:TextStyle(color:Palette.muted,fontSize:13,height:1.5)),
            SizedBox(height:23),
            Row(children:[Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(value:challenge.progressRatio,minHeight:9,backgroundColor:Palette.ink,color:Palette.gold))),SizedBox(width:12),Text(x12oText(context, '${challenge.progress}/${challenge.targetScore}'),style:TextStyle(fontWeight:FontWeight.w900,fontSize:12))]),
            SizedBox(height:19),
            Row(children:[Icon(Icons.workspace_premium_rounded,color:Palette.gold,size:22),SizedBox(width:8),Text('+ ${challenge.rewardXp} ' + x12oText(context, 'XP REWARD'),style:TextStyle(fontWeight:FontWeight.w900,fontSize:11))]),
            SizedBox(height:18),
            if(challenge.completed)Row(children:[Icon(Icons.check_circle_rounded,color:Palette.cyan),SizedBox(width:8),Text(x12oText(context, 'MISSION COMPLETE'),style:TextStyle(color:Palette.cyan,fontWeight:FontWeight.w900,fontSize:11))])
            else SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:() async { await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>GameScreen())); if(mounted)setState(_refresh); },icon:Icon(Icons.sports_esports_rounded),label:Text(x12oText(context, 'PLAY CLASSIC')))),
          ])),
        SizedBox(height:16),
        Row(children:[
          Expanded(child:Container(padding:EdgeInsets.all(14),decoration:BoxDecoration(color:Palette.panel,borderRadius:BorderRadius.circular(14),border:Border.all(color:Palette.line)),child:Row(children:[
            Icon(Icons.local_fire_department_rounded,color:Palette.coral,size:22),SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(x12oText(context, 'CURRENT STREAK'),style:TextStyle(color:Palette.muted,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.7)),
              Text(x12oText(context, '${challenge.currentStreak} ' + x12oText(context, 'DAYS')),style:TextStyle(fontSize:15,fontWeight:FontWeight.w900)),
            ])),
          ]))),
          SizedBox(width:9),
          Expanded(child:Container(padding:EdgeInsets.all(14),decoration:BoxDecoration(color:Palette.panel,borderRadius:BorderRadius.circular(14),border:Border.all(color:Palette.line)),child:Row(children:[
            Icon(Icons.emoji_events_rounded,color:Palette.gold,size:22),SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(x12oText(context, 'PERSONAL BEST'),style:TextStyle(color:Palette.muted,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.7)),
              Text(x12oText(context, '${challenge.bestStreak} ' + x12oText(context, 'DAYS')),style:TextStyle(fontSize:15,fontWeight:FontWeight.w900)),
            ])),
          ]))),
        ]),
        SizedBox(height:17),
        Text(x12oText(context, 'HOW IT WORKS'),style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1.2)),
        SizedBox(height:9),
        Text(x12oText(context, 'Finish any Classic, AI or Arena match with enough points on the X side. Your best score today counts. The 50 XP reward is granted once, and a fresh mission arrives tomorrow.'),style:TextStyle(color:Palette.muted,fontSize:12,height:1.6)),
        SizedBox(height:12),
        Text(x12oText(context, 'Your challenge progress and reward are stored privately on this device.'),style:TextStyle(color:Palette.muted,fontSize:10)),
      ]);
    }),
  );
}
