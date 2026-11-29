import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app.dart';
import '../l10n/translations.dart';
import '../game/arena_abilities.dart';
import '../game/arena_engine.dart';
import '../game/game_state.dart';
import '../game/game_engine.dart';
import '../game/match_repository.dart';
import '../game/match_protocol.dart';
import '../game/player_profile.dart';

class ArenaScreen extends StatefulWidget {
 const ArenaScreen({super.key});
 @override State<ArenaScreen> createState()=>_ArenaScreenState();
}
class _ArenaScreenState extends State<ArenaScreen>{
 ArenaState state=ArenaState();
 ArenaAbility? selected;
 bool targeting=false;
 bool _recorded=false;
 int lastMovePoints=0;
 int _revision=0;
 String _playerName='Player';
 @override void initState(){super.initState();X12OProfileStore.load().then((profile){if(mounted)setState(()=>_playerName=profile.name);});}
 final List<MatchCommand> _commands=[];
 Color tint(Mark m)=>m==Mark.x?Palette.cyan:Palette.coral;
 void message(String s){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(x12oText(context,s)), duration:Duration(seconds:2)));}
 void ability(ArenaAbility a){
  if(state.energyFor(state.game.turn)<a.cost){message('Not enough energy.');return;}
  if(a==ArenaAbility.scanner||a==ArenaAbility.doubleMove){
   try{
    final command=MatchCommand.useAbility(sequence:_revision,actor:state.game.turn,ability:a);
    final transition=MatchReducer.apply(mode:MatchMode.arena,revision:_revision,game:state.game,arena:state,command:command);
    setState((){state=transition.arena!;_revision=transition.revision;_commands.add(command);selected=null;targeting=false;lastMovePoints=0;});
    message(a==ArenaAbility.scanner?'Threat scan complete.':'Double move armed. Place twice.');
   }catch(e){message(e.toString());}
  }else{setState((){selected=a;targeting=true;});message('Choose a target cell.');}
 }
 void cell(int i){
  try{
   if(targeting){
    final command=MatchCommand.useAbility(sequence:_revision,actor:state.game.turn,ability:selected!,target:i);
    final transition=MatchReducer.apply(mode:MatchMode.arena,revision:_revision,game:state.game,arena:state,command:command);
    setState((){state=transition.arena!;_revision=transition.revision;_commands.add(command);selected=null;targeting=false;lastMovePoints=0;});
    HapticFeedback.mediumImpact();
   }else{
    final player=state.game.turn;
    final points=GameEngine.pointsForMove(List<Mark?>.of(state.game.board)..[i]=player,i,player);
    final command=MatchCommand.place(sequence:_revision,actor:player,cell:i);
    final transition=MatchReducer.apply(mode:MatchMode.arena,revision:_revision,game:state.game,arena:state,command:command);
    setState((){state=transition.arena!;_revision=transition.revision;_commands.add(command);lastMovePoints=points;});
    HapticFeedback.selectionClick();
    if(points>0)HapticFeedback.heavyImpact();
   }
   if(state.game.finished&&!_recorded){_recorded=true;MatchRepository.record(mode:'Arena local',xScore:state.game.xScore,oScore:state.game.oScore,moves:state.game.moves,replay:_commands);}
  }catch(e){message(e.toString().replaceFirst('Bad state: ',''));}
 }
 @override Widget build(BuildContext context){
  final g=state.game,p=g.turn,c=tint(p),winner=g.winner;
  return Scaffold(appBar:AppBar(title:Text(x12oText(context, 'ARENA // TACTICAL'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w900,letterSpacing:1.3))),
   body:SafeArea(child:Column(children:[
    Padding(padding:EdgeInsets.all(10),child:Row(children:[player(Mark.x),SizedBox(width:8),player(Mark.o)])),
    Container(margin:EdgeInsets.symmetric(horizontal:10),padding:EdgeInsets.symmetric(horizontal:13,vertical:12),decoration:BoxDecoration(gradient:LinearGradient(colors:[c.withValues(alpha:.14),Palette.panel]),borderRadius:BorderRadius.circular(13),border:Border.all(color:c.withValues(alpha:.42)),boxShadow:[BoxShadow(color:c.withValues(alpha:.08),blurRadius:16)]),
     child:Row(children:[Icon(g.finished?Icons.emoji_events_rounded:Icons.bolt,color:g.finished?Palette.gold:c),SizedBox(width:7),Expanded(child:Text(g.finished?(winner==null?x12oText(context,'MATCH DRAW'):x12oText(context,'PLAYER {mark} WINS').replaceAll('{mark}',winner.symbol)):targeting?x12oText(context,'TARGET: {ability}').replaceAll('{ability}',x12oText(context,selected!.title.toUpperCase())):x12oText(context,'PLAYER {mark} — YOUR TURN').replaceAll('{mark}',p.symbol),style:TextStyle(fontSize:10,fontWeight:FontWeight.w900))),Text(g.moves.toString()+'/144',style:TextStyle(color:Palette.muted,fontSize:10))])),
    Expanded(child:Center(child:AspectRatio(aspectRatio:1,child:Container(margin:EdgeInsets.all(7),padding:EdgeInsets.all(5),decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Palette.panel2,Palette.ink]),borderRadius:BorderRadius.circular(18),border:Border.all(color:Palette.coral.withValues(alpha:.25)),boxShadow:[BoxShadow(color:Palette.cyan.withValues(alpha:.07),blurRadius:22)]),
     child:GridView.builder(physics:NeverScrollableScrollPhysics(),itemCount:144,gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:12,crossAxisSpacing:3,mainAxisSpacing:3),
      itemBuilder:(_,i){final m=g.board[i],blocked=state.blockedCells.contains(i),scan=state.scannerHints.contains(i),shield=state.protectedCells.contains(i);return GestureDetector(onTap:()=>cell(i),child:Container(decoration:BoxDecoration(color:blocked?Palette.coral.withValues(alpha:.2):m==null?Palette.panel2:tint(m).withValues(alpha:.14),borderRadius:BorderRadius.circular(4),border:Border.all(color:g.lastMove==i&&lastMovePoints>0?Palette.gold:scan?Palette.gold:shield?Palette.cyan:g.lastMove==i&&m!=null?tint(m):Palette.line,width:g.lastMove==i&&lastMovePoints>0?1.5:scan||shield||g.lastMove==i?1.2:.5)),child:Center(child:Text(blocked?'×':m?.symbol??(scan?'!':shield?'◆':''),style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:blocked?Palette.coral:scan?Palette.gold:shield?Palette.cyan:m==null?Palette.muted:tint(m))))));}))))),
    Padding(padding:EdgeInsets.fromLTRB(10,5,10,12),child:Column(children:[
     Row(children:[Expanded(child:Text(x12oText(context, 'TACTICAL ABILITIES'),style:TextStyle(fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1))),Text(state.energyFor(p).toString()+'/6 '+x12oText(context,'ENERGY'),style:TextStyle(color:c,fontWeight:FontWeight.w900,fontSize:10))]),
     SizedBox(height:7),Wrap(spacing:6,runSpacing:6,children:ArenaAbility.values.map((a)=>SizedBox(width:(MediaQuery.sizeOf(context).width-34)/3,child:Material(color:Palette.panel,borderRadius:BorderRadius.circular(9),child:InkWell(onTap:g.finished?null:()=>ability(a),borderRadius:BorderRadius.circular(9),child:Container(padding:EdgeInsets.symmetric(vertical:9,horizontal:5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(9),border:Border.all(color:selected==a?Palette.cyan:Palette.line)),child:Column(children:[Text(x12oText(context,a.title.toUpperCase()),style:TextStyle(fontSize:9,fontWeight:FontWeight.w900)),Text(a.cost.toString()+' '+x12oText(context,'ENERGY'),style:TextStyle(color:Palette.muted,fontSize:8))])))))).toList()),
     if(targeting)TextButton(onPressed:()=>setState((){selected=null;targeting=false;}),child:Text(x12oText(context, 'CANCEL TARGET'))),
     if(g.finished) ...[SizedBox(height:8),Text(winner==null?x12oText(context,'A PERFECT DRAW'):x12oText(context,'PLAYER {mark} WINS').replaceAll('{mark}',winner.symbol),style:TextStyle(color:Palette.gold,fontSize:12,fontWeight:FontWeight.w900,letterSpacing:.7)),SizedBox(height:8),FilledButton(onPressed:(){setState((){state=ArenaState();_recorded=false;selected=null;targeting=false;lastMovePoints=0;_revision=0;_commands.clear();});},child:Text(x12oText(context, 'PLAY AGAIN')))],
    ]))
   ])));
 }
 Widget player(Mark m){final active=state.game.turn==m,accent=tint(m);return Expanded(child:AnimatedContainer(duration:Duration(milliseconds:240),padding:EdgeInsets.all(10),decoration:BoxDecoration(gradient:LinearGradient(colors:active?[accent.withValues(alpha:.18),Palette.panel]:[Palette.panel2,Palette.panel]),borderRadius:BorderRadius.circular(14),border:Border.all(color:active?accent.withValues(alpha:.8):Palette.line,width:active?1.4:1),boxShadow:active?[BoxShadow(color:accent.withValues(alpha:.12),blurRadius:16)]:null),child:Row(children:[Container(width:34,height:34,decoration:BoxDecoration(color:accent.withValues(alpha:.13),borderRadius:BorderRadius.circular(10),border:Border.all(color:accent.withValues(alpha:.35))),child:Center(child:Text(m.symbol,style:TextStyle(color:accent,fontSize:22,fontWeight:FontWeight.w900)))),SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(m==Mark.x?_playerName:'Opponent',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:9,fontWeight:FontWeight.w900)),Text(state.energyFor(m).toString()+' '+x12oText(context,'ENERGY'),style:TextStyle(fontSize:8,color:accent))])),Text((m==Mark.x?state.game.xScore:state.game.oScore).toString(),style:TextStyle(fontSize:23,fontWeight:FontWeight.w900,color:active?accent:Colors.white))])));}
}
