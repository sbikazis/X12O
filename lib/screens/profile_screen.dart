import 'dart:io';
import 'package:flutter/material.dart';
import '../app.dart';
import '../l10n/translations.dart';
import '../game/match_repository.dart';
import '../game/player_profile.dart';
import 'nexus_replay_screen.dart';
import 'profile_editor_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override State<ProfileScreen> createState()=>_ProfileScreenState();
}
class _ProfileScreenState extends State<ProfileScreen>{
 late Future<PlayerStats> _stats;
 late Future<CloudProfileSnapshot?> _cloud;
 X12OPlayerProfile _profile = X12OPlayerProfile.defaults;
 @override void initState(){super.initState();_stats=MatchRepository.stats();_cloud=X12OProfileStore.cloudSnapshot();_loadProfile();}
 Future<void> _loadProfile() async { final profile=await X12OProfileStore.load(); if(mounted)setState(()=>_profile=profile); }
 void _refresh(){setState(()=>_stats=MatchRepository.stats());_cloud=X12OProfileStore.cloudSnapshot();}
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:Text(x12oText(context, 'PLAYER PROFILE'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w900,letterSpacing:1.5)),actions:[IconButton(onPressed:() async { final changed=await Navigator.of(context).push<bool>(MaterialPageRoute(builder:(_) => const ProfileEditorScreen())); if(changed==true && mounted) await _loadProfile(); },icon:Icon(Icons.edit_rounded),tooltip:x12oText(context,'EDIT PROFILE')),IconButton(onPressed:_refresh,icon:Icon(Icons.refresh_rounded))]),
  body:FutureBuilder<PlayerStats>(future:_stats,builder:(context,snapshot){
   if(snapshot.connectionState==ConnectionState.waiting)return Center(child:CircularProgressIndicator());
   final stats=snapshot.data??PlayerStats(0,0,0,0,0,0,[]);
   return ListView(padding:EdgeInsets.all(20),children:[
    Container(padding:EdgeInsets.all(21),decoration:BoxDecoration(borderRadius:BorderRadius.circular(23),gradient:LinearGradient(colors:[Color(0xFF20384C),Palette.panel],begin:Alignment.topLeft,end:Alignment.bottomRight),border:Border.all(color:Palette.cyan.withValues(alpha:.25))),
     child:Column(children:[
      CircleAvatar(radius:34,backgroundColor:Color(0xFF254354),backgroundImage:X12OProfileStore.avatarExists(_profile.avatarPath)?FileImage(File(_profile.avatarPath!)):null,child:X12OProfileStore.avatarExists(_profile.avatarPath)?null:Icon(Icons.person_rounded,size:34,color:Palette.cyan)),
      SizedBox(height:10),
      Text(_profile.name,style:TextStyle(fontSize:19,fontWeight:FontWeight.w900)),
      SizedBox(height:3),
      Text(_profile.title.toUpperCase(),style:TextStyle(color:Palette.gold,fontSize:9,fontWeight:FontWeight.w900,letterSpacing:1)),
      if (_profile.country.isNotEmpty || _profile.region.isNotEmpty) Padding(padding:EdgeInsets.only(top:5),child:Text([_profile.region, _profile.country].where((v)=>v.trim().isNotEmpty).join(' · '),style:TextStyle(color:Palette.muted,fontSize:10))),
      if(_profile.bio.isNotEmpty) Padding(padding:EdgeInsets.only(top:5),child:Text(_profile.bio,textAlign:TextAlign.center,style:TextStyle(color:Palette.muted,fontSize:10))),
      SizedBox(height:12),Text(x12oText(context, 'LEVEL {level}').replaceAll('{level}', stats.level.toString()),style:TextStyle(fontSize:19,fontWeight:FontWeight.w900,letterSpacing:1.2)),
      SizedBox(height:4),Text(x12oText(context, '{xp} XP  ·  {remaining} XP TO NEXT LEVEL').replaceAll('{xp}', stats.xp.toString()).replaceAll('{remaining}', (100-stats.levelProgress).toString()),style:TextStyle(color:Palette.muted,fontSize:10,fontWeight:FontWeight.w800)),
      SizedBox(height:11),
      ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(value:stats.levelProgress/100,minHeight:8,backgroundColor:Palette.ink,color:Palette.cyan)),
      SizedBox(height:17),
      Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
       _Stat(stats.matches.toString(),'MATCHES'),_Stat(stats.wins.toString(),'X WINS'),_Stat(stats.winRate.toString()+'%','WIN RATE'),
      ]),
     ])),
    SizedBox(height:22),
    Text(x12oText(context, 'CAREER RECORD'),style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.3,fontSize:11)),
    SizedBox(height:10),
    Row(children:[
     Expanded(child:_Metric('DRAWS',stats.draws.toString(),Palette.gold)),
     SizedBox(width:8),Expanded(child:_Metric('LOSSES',stats.losses.toString(),Palette.coral)),
     SizedBox(width:8),Expanded(child:_Metric('POINTS',stats.points.toString(),Palette.cyan)),
    ]),
    SizedBox(height:23),
    _globalLadder(),
    SizedBox(height:23),
    Text(x12oText(context, 'ACHIEVEMENTS'),style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.3,fontSize:11)),
    SizedBox(height:10),
    Wrap(spacing:8,runSpacing:8,children:stats.achievements.map((a)=>Container(width:(MediaQuery.sizeOf(context).width-48)/2,padding:EdgeInsets.all(12),decoration:BoxDecoration(color:a.unlocked?Palette.cyan.withValues(alpha:.09):Palette.panel,borderRadius:BorderRadius.circular(12),border:Border.all(color:a.unlocked?Palette.cyan.withValues(alpha:.35):Palette.line)),child:Row(children:[
     Icon(a.unlocked?Icons.workspace_premium_rounded:Icons.lock_outline_rounded,color:a.unlocked?Palette.gold:Palette.muted,size:19),
     SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(x12oText(context,a.title),style:TextStyle(fontSize:9,fontWeight:FontWeight.w900,color:a.unlocked?Colors.white:Palette.muted)),
      SizedBox(height:3),Text(x12oText(context,a.description),style:TextStyle(fontSize:8,color:Palette.muted)),
     ])),
    ]))).toList()),
    SizedBox(height:23),
    Row(children:[Expanded(child:Text(x12oText(context, 'RECENT MATCHES'),style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.3,fontSize:11))),Text(stats.matches==0?x12oText(context,'NO MATCHES YET'):stats.matches.toString()+' '+x12oText(context,'SAVED'),style:TextStyle(color:Palette.muted,fontSize:9,fontWeight:FontWeight.w800))]),
    SizedBox(height:9),
    if(stats.recent.isEmpty)Container(padding:EdgeInsets.all(20),decoration:BoxDecoration(color:Palette.panel,borderRadius:BorderRadius.circular(15),border:Border.all(color:Palette.line)),child:Column(children:[Icon(Icons.sports_esports_rounded,color:Palette.gold,size:28),SizedBox(height:9),Text(x12oText(context, 'YOUR FIRST MATCH IS WAITING'),style:TextStyle(fontWeight:FontWeight.w900,fontSize:11)),SizedBox(height:5),Text(x12oText(context, 'Finish a Classic, AI or Arena match and its result will appear here.'),textAlign:TextAlign.center,style:TextStyle(color:Palette.muted,fontSize:11,height:1.5))]))
    else ...stats.recent.take(12).map((match){
     final win=match.winner?.name=='x',draw=match.winner==null;
     final color=draw?Palette.gold:win?Palette.cyan:Palette.coral;
     return Container(margin:EdgeInsets.only(bottom:7),padding:EdgeInsets.symmetric(horizontal:12,vertical:11),decoration:BoxDecoration(color:Palette.panel,borderRadius:BorderRadius.circular(12),border:Border.all(color:Palette.line)),child:Row(children:[
      Container(width:32,height:32,decoration:BoxDecoration(color:color.withValues(alpha:.12),borderRadius:BorderRadius.circular(9)),child:Icon(draw?Icons.balance_rounded:win?Icons.emoji_events_rounded:Icons.flag_rounded,color:color,size:17)),
      SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(x12oText(context,match.mode.toUpperCase()),style:TextStyle(fontSize:10,fontWeight:FontWeight.w900)),Text(_date(match.playedAt)+' · '+match.moves.toString()+' '+x12oText(context,'MOVES')+'  ·  +'+match.xpEarned.toString()+' XP',style:TextStyle(fontSize:9,color:Palette.muted))])),
      Text(match.xScore.toString()+' : '+match.oScore.toString(),style:TextStyle(fontSize:13,fontWeight:FontWeight.w900,color:color)),
      SizedBox(width:8),Text(x12oText(context,draw?'DRAW':win?'WIN':'LOSS'),style:TextStyle(fontSize:8,fontWeight:FontWeight.w900,color:color)),
     ]));
    }),
    SizedBox(height:12),
    Text(x12oText(context, 'Local matches stay on this device. Ranked online matches update your cloud rating, wins, XP and private online match history.'),style:TextStyle(color:Palette.muted,fontSize:11,height:1.5)),
   ]);
  }),
 );
 Widget _globalLadder()=>FutureBuilder<CloudProfileSnapshot?>(
  future:_cloud,
  builder:(context,snapshot){
   if(snapshot.connectionState==ConnectionState.waiting)return Container(padding:EdgeInsets.all(18),decoration:BoxDecoration(color:Palette.panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:Palette.line)),child:Row(children:[SizedBox(width:17,height:17,child:CircularProgressIndicator(strokeWidth:2,color:Palette.cyan)),SizedBox(width:11),Text(x12oText(context,'SYNCING GLOBAL LADDER'),style:TextStyle(fontSize:9,fontWeight:FontWeight.w900,letterSpacing:1))]));
   final cloud=snapshot.data;
   if(cloud==null)return Container(padding:EdgeInsets.all(16),decoration:BoxDecoration(color:Palette.panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:Palette.line)),child:Row(children:[Icon(Icons.cloud_off_rounded,color:Palette.muted,size:20),SizedBox(width:10),Expanded(child:Text(x12oText(context,'ONLINE RANKING WILL APPEAR WHEN YOUR PROFILE CONNECTS.'),style:TextStyle(color:Palette.muted,fontSize:9,height:1.5,fontWeight:FontWeight.w800))),IconButton(onPressed:()=>setState(()=>_cloud=X12OProfileStore.cloudSnapshot()),icon:Icon(Icons.refresh_rounded,color:Palette.cyan,size:18))]));
   final player=cloud.player;
   final rank=cloud.rank;
   return Container(padding:EdgeInsets.all(16),decoration:BoxDecoration(borderRadius:BorderRadius.circular(17),gradient:LinearGradient(colors:[Color(0xFF1B3548),Palette.panel],begin:Alignment.topLeft,end:Alignment.bottomRight),border:Border.all(color:Palette.cyan.withValues(alpha:.28))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Icon(Icons.public_rounded,color:Palette.cyan,size:18),SizedBox(width:8),Expanded(child:Text(x12oText(context,'GLOBAL LADDER'),style:TextStyle(fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.3))),Text(rank==0?x12oText(context,'TOP 10+'): '#'+rank.toString(),style:TextStyle(color:Palette.gold,fontSize:11,fontWeight:FontWeight.w900))]),
    SizedBox(height:13),
    Row(children:[Expanded(child:_Stat((player['rating']??1000).toString(),'ELO RATING')),Expanded(child:_Stat((player['wins']??0).toString(),'ONLINE WINS')),Expanded(child:_Stat((player['matchesPlayed']??0).toString(),'RANKED MATCHES'))]),
    if(cloud.leaderboard.isNotEmpty)...[
     SizedBox(height:14),Divider(color:Palette.line),Text(x12oText(context,'TOP RIVALS'),style:TextStyle(color:Palette.muted,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:1)),
     SizedBox(height:7),
     ...cloud.leaderboard.take(5).toList().asMap().entries.map((entry){
      final item=entry.value;final mine=item['id']==player['id'];
      return Padding(padding:EdgeInsets.symmetric(vertical:5),child:Row(children:[
       SizedBox(width:25,child:Text('#'+(entry.key+1).toString(),style:TextStyle(color:mine?Palette.gold:Palette.muted,fontSize:10,fontWeight:FontWeight.w900))),
       Expanded(child:Text((item['name']??'Player').toString(),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:mine?Palette.cyan:Colors.white,fontSize:10,fontWeight:mine?FontWeight.w900:FontWeight.w700))),
       Text((item['rating']??1000).toString(),style:TextStyle(color:Palette.gold,fontSize:10,fontWeight:FontWeight.w900)),
      ]));
     }),
    ],
    if(cloud.matches.isNotEmpty)...[
     SizedBox(height:13),Divider(color:Palette.line),Text(x12oText(context,'LATEST ONLINE MATCHES'),style:TextStyle(color:Palette.muted,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:1)),
     SizedBox(height:7),
     ...cloud.matches.take(4).map((entry){
      final result=(entry['result']??'draw').toString();final color=result=='win'?Palette.cyan:result=='loss'?Palette.coral:Palette.gold;
      final date=DateTime.fromMillisecondsSinceEpoch((entry['started_at'] as num?)?.toInt()??0).toLocal();
      final mode=(entry['mode']??'online').toString().toUpperCase();
      return Padding(padding:EdgeInsets.symmetric(vertical:5),child:Row(children:[
       Icon(result=='win'?Icons.emoji_events_rounded:result=='loss'?Icons.flag_rounded:Icons.balance_rounded,color:color,size:14),SizedBox(width:8),
       Expanded(child:Text(mode+' · '+(entry['opponent_name']??'Rival').toString()+' · '+date.toString().substring(0,10),style:TextStyle(fontSize:9,color:Palette.muted))),
       Text((entry['score_x']??0).toString()+' : '+(entry['score_o']??0).toString(),style:TextStyle(color:color,fontSize:10,fontWeight:FontWeight.w900)),
       if(mode=='NEXUS' && entry['id'] is String && ((entry['replay_event_count'] as num?)?.toInt() ?? 0) > 0) IconButton(
        visualDensity:VisualDensity.compact,
        padding:EdgeInsets.zero,
        constraints:BoxConstraints.tightFor(width:30,height:30),
        tooltip:'VIEW MATCH RECAP',
        onPressed:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>NexusReplayScreen(matchId:entry['id'] as String))),
        icon:Icon(Icons.timeline_rounded,color:Palette.cyan,size:17),
       ),
      ]));
     }),
    ],
   ]));
  },
 );
 String _date(DateTime d){final local=d.toLocal();return '${local.year}-${local.month.toString().padLeft(2,'0')}-${local.day.toString().padLeft(2,'0')}';}
}
class _Stat extends StatelessWidget{
 const _Stat(this.value,this.label);final String value,label;
 @override Widget build(BuildContext context)=>Column(children:[Text(value,style:TextStyle(fontSize:21,fontWeight:FontWeight.w900)),SizedBox(height:3),Text(x12oText(context,label),style:TextStyle(color:Palette.muted,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.8))]);
}
class _Metric extends StatelessWidget{
 const _Metric(this.label,this.value,this.color);final String label,value;final Color color;
 @override Widget build(BuildContext context)=>Container(padding:EdgeInsets.symmetric(vertical:13,horizontal:8),decoration:BoxDecoration(color:Palette.panel,borderRadius:BorderRadius.circular(12),border:Border.all(color:Palette.line)),child:Column(children:[Text(value,style:TextStyle(fontSize:19,fontWeight:FontWeight.w900,color:color)),SizedBox(height:4),Text(x12oText(context,label),style:TextStyle(color:Palette.muted,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.8))]));
}
