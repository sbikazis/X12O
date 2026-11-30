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
import '../game/ai_opponent.dart';
import '../game/tactic_opponent.dart';
import 'tactical_academy_screen.dart';
import 'rules_screen.dart';

class ArenaScreen extends StatefulWidget {
 const ArenaScreen({super.key, this.vsAi = false});
 final bool vsAi;
 @override State<ArenaScreen> createState()=>_ArenaScreenState();
}
class _ArenaScreenState extends State<ArenaScreen>{
 ArenaState state=ArenaState();
 ArenaAbility? selected;
 bool targeting=false;
 bool _recorded=false;
 bool _aiThinking=false;
 AiDifficulty difficulty=AiDifficulty.medium;
 int lastMovePoints=0;
 int _revision=0;
 int? _impactCell;
 ArenaAbility? _lastAbility;
 String _playerName='Player';
 @override void initState(){super.initState();X12OProfileStore.load().then((profile){if(mounted)setState(()=>_playerName=profile.name);});}
 final List<MatchCommand> _commands=[];
 Color tint(Mark m)=>m==Mark.x?Palette.cyan:Palette.coral;
 void message(String s){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(x12oText(context,s)), duration:Duration(seconds:2)));}
 void ability(ArenaAbility a){
  if(_aiThinking||(widget.vsAi&&state.game.turn==Mark.o))return;
  if(state.energyFor(state.game.turn)<a.cost){message('Not enough energy.');return;}
  if(a==ArenaAbility.scanner||a==ArenaAbility.doubleMove){
   try{
    final command=MatchCommand.useAbility(sequence:_revision,actor:state.game.turn,ability:a);
    final transition=MatchReducer.apply(mode:MatchMode.arena,revision:_revision,game:state.game,arena:state,command:command);
    setState((){state=transition.arena!;_revision=transition.revision;_commands.add(command);selected=null;targeting=false;lastMovePoints=0;_lastAbility=a;_impactCell=null;});
    message(a==ArenaAbility.scanner?'Threat scan complete.':'Double move armed. Place twice.');
    if(widget.vsAi&&state.game.turn==Mark.o)_scheduleAiTurn();
   }catch(e){message(e.toString());}
  }else{setState((){selected=a;targeting=true;});message('Choose a target cell.');}
 }
 void cell(int i){
  if(_aiThinking||(widget.vsAi&&state.game.turn==Mark.o))return;
  try{
   if(targeting){
    final usedAbility=selected!;
    final command=MatchCommand.useAbility(sequence:_revision,actor:state.game.turn,ability:usedAbility,target:i);
    final transition=MatchReducer.apply(mode:MatchMode.arena,revision:_revision,game:state.game,arena:state,command:command);
    setState((){state=transition.arena!;_revision=transition.revision;_commands.add(command);selected=null;targeting=false;lastMovePoints=0;_impactCell=i;_lastAbility=usedAbility;});
    HapticFeedback.mediumImpact();
    Future.delayed(Duration(milliseconds:420),(){if(mounted&&_impactCell==i)setState(()=>_impactCell=null);});
   }else{
    final player=state.game.turn;
    final points=GameEngine.pointsForMove(List<Mark?>.of(state.game.board)..[i]=player,i,player);
    final command=MatchCommand.place(sequence:_revision,actor:player,cell:i);
    final transition=MatchReducer.apply(mode:MatchMode.arena,revision:_revision,game:state.game,arena:state,command:command);
    setState((){state=transition.arena!;_revision=transition.revision;_commands.add(command);lastMovePoints=points+transition.game.lastMoveBonusPoints;_impactCell=i;_lastAbility=null;});
    HapticFeedback.selectionClick();
    Future.delayed(Duration(milliseconds:420),(){if(mounted&&_impactCell==i)setState(()=>_impactCell=null);});
    if(points>0)HapticFeedback.heavyImpact();
   }
   if(state.game.finished){_recordResult();}else if(widget.vsAi&&state.game.turn==Mark.o){_scheduleAiTurn();}
  }catch(e){message(e.toString().replaceFirst('Bad state: ',''));}
 }
 void _recordResult(){
  if(_recorded||!state.game.finished)return;
  _recorded=true;
  MatchRepository.record(mode:widget.vsAi?'Tactic / AI / ${difficulty.name}':'Tactic local',xScore:state.game.xScore,oScore:state.game.oScore,moves:state.game.moves,replay:_commands);
 }
 void _resetMatch(){
  setState((){state=ArenaState();_recorded=false;_aiThinking=false;selected=null;targeting=false;lastMovePoints=0;_revision=0;_impactCell=null;_lastAbility=null;_commands.clear();});
 }
 void _scheduleAiTurn(){
  if(!widget.vsAi||_aiThinking||state.game.finished||state.game.turn!=Mark.o)return;
  setState(()=>_aiThinking=true);
  Future.delayed(const Duration(milliseconds:650),(){
   if(!mounted)return;
   if(state.game.finished||state.game.turn!=Mark.o){setState(()=>_aiThinking=false);return;}
   try{
    final before=state.game;
    final action=TacticOpponent.chooseAction(state,difficulty:difficulty);
    final command=action.ability!=null
      ?MatchCommand.useAbility(sequence:_revision,actor:Mark.o,ability:action.ability!,target:action.target)
      :MatchCommand.place(sequence:_revision,actor:Mark.o,cell:action.cell!);
    final transition=MatchReducer.apply(mode:MatchMode.arena,revision:_revision,game:state.game,arena:state,command:command);
    final gained=action.cell==null?0:transition.game.oScore-before.oScore;
    setState((){
     state=transition.arena!;_revision=transition.revision;_commands.add(command);
     lastMovePoints=gained;_impactCell=action.target??action.cell;_lastAbility=action.ability;_aiThinking=false;
    });
    if(action.cell!=null)HapticFeedback.selectionClick();
    if(state.game.finished){_recordResult();}else if(state.game.turn==Mark.o){_scheduleAiTurn();}
   }catch(error){
    if(mounted){setState(()=>_aiThinking=false);message(error.toString().replaceFirst('Bad state: ',''));}
   }
  });
 }
 @override Widget build(BuildContext context){
  final g=state.game,p=g.turn,c=tint(p),winner=g.winner;
  return Scaffold(backgroundColor:Palette.ink,appBar:AppBar(leading:IconButton(onPressed:()=>Navigator.of(context).maybePop(),icon:Icon(Icons.arrow_back_rounded,color:Palette.muted)),title:Column(mainAxisSize:MainAxisSize.min,children:[Text(x12oText(context, 'DOMINION // X12O'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w900,letterSpacing:1.5)),Text(x12oText(context,'TACTICAL ABILITIES').toUpperCase(),style:TextStyle(fontSize:8,color:Palette.muted,letterSpacing:1.4))]),actions:[if(widget.vsAi)PopupMenuButton<AiDifficulty>(tooltip:'AI difficulty',icon:Icon(Icons.tune_rounded,color:Palette.cyan),onSelected:(value){setState(()=>difficulty=value);_resetMatch();},itemBuilder:(_)=>AiDifficulty.values.map((d)=>PopupMenuItem(value:d,child:SizedBox(width:230,child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text(x12oText(context,d.name.toUpperCase()),style:TextStyle(fontWeight:FontWeight.w900,fontSize:11)),SizedBox(height:3),Text(x12oText(context,d.styleName),style:TextStyle(color:Palette.cyan,fontSize:9,fontWeight:FontWeight.w800)),Text(x12oText(context,d.styleDescription),style:TextStyle(color:Palette.muted,fontSize:9))])))).toList()),IconButton(tooltip:'TACTICAL ACADEMY',onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>const TacticalAcademyScreen())),icon:Icon(Icons.school_rounded,color:Palette.violet)),IconButton(tooltip:'FIELD GUIDE',onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>const RulesScreen())),icon:Icon(Icons.menu_book_rounded,color:Palette.gold)),Padding(padding:EdgeInsets.only(right:14),child:Center(child:Container(padding:EdgeInsets.symmetric(horizontal:9,vertical:6),decoration:BoxDecoration(color:Palette.gold.withValues(alpha:.09),borderRadius:BorderRadius.circular(8),border:Border.all(color:Palette.gold.withValues(alpha:.3))),child:Row(children:[Icon(Icons.military_tech_rounded,color:Palette.gold,size:14),SizedBox(width:4),Text('DOMINION',style:TextStyle(color:Palette.gold,fontSize:9,fontWeight:FontWeight.w900))]))))]),
   body:SafeArea(child:Column(children:[
    Padding(padding:EdgeInsets.all(10),child:Row(children:[player(Mark.x),SizedBox(width:8),player(Mark.o)])),
    Container(margin:EdgeInsets.symmetric(horizontal:10),padding:EdgeInsets.symmetric(horizontal:13,vertical:12),decoration:BoxDecoration(gradient:LinearGradient(colors:[c.withValues(alpha:.14),Palette.panel]),borderRadius:BorderRadius.circular(13),border:Border.all(color:c.withValues(alpha:.42)),boxShadow:[BoxShadow(color:c.withValues(alpha:.08),blurRadius:16)]),
     child:Row(children:[Icon(g.finished?Icons.emoji_events_rounded:Icons.bolt,color:g.finished?Palette.gold:c),SizedBox(width:7),Expanded(child:Text(g.finished?(winner==null?x12oText(context,'MATCH DRAW'):x12oText(context,'PLAYER {mark} WINS').replaceAll('{mark}',winner.symbol)):_aiThinking?x12oText(context,'AI IS THINKING'):targeting?x12oText(context,'TARGET: {ability}').replaceAll('{ability}',x12oText(context,selected!.title.toUpperCase())):x12oText(context,'PLAYER {mark} — YOUR TURN').replaceAll('{mark}',p.symbol),style:TextStyle(fontSize:10,fontWeight:FontWeight.w900))),if(lastMovePoints>0)Text('+$lastMovePoints',style:TextStyle(color:Palette.gold,fontSize:10,fontWeight:FontWeight.w900)),Text(g.moves.toString()+'/144',style:TextStyle(color:Palette.muted,fontSize:10))])),
    Container(margin:EdgeInsets.symmetric(horizontal:10,vertical:6),padding:EdgeInsets.symmetric(horizontal:12,vertical:9),decoration:BoxDecoration(color:Palette.gold.withValues(alpha:.07),borderRadius:BorderRadius.circular(10),border:Border.all(color:Palette.gold.withValues(alpha:.22))),child:Row(children:[Icon(Icons.local_fire_department_rounded,color:Palette.gold,size:13),SizedBox(width:6),Expanded(child:Text(state.finalClash?x12oText(context,'FINAL CLASH'):x12oText(context,'HOT ZONE')+'  ·  ${(g.hotZoneIndex~/4)*3+1}-${(g.hotZoneIndex~/4)*3+3} / ${(g.hotZoneIndex%4)*3+1}-${(g.hotZoneIndex%4)*3+3}'+(g.hotZoneClaimedEpoch==g.hotZoneEpoch&&g.hotZoneClaimedBy!=null?'  ·  ${x12oText(context, "CLAIMED BY")} ${g.hotZoneClaimedBy!.symbol}':'  ·  ${x12oText(context, "OPEN")}'),style:TextStyle(color:Palette.gold,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.5))),Text('${x12oText(context,'STREAK')} X ${g.xMomentum} · O ${g.oMomentum}',style:TextStyle(color:Palette.muted,fontSize:8,fontWeight:FontWeight.w800))])),
    if(g.lastMoveEvents.isNotEmpty) Padding(padding:EdgeInsets.symmetric(horizontal:12,vertical:2),child:Align(alignment:Alignment.centerLeft,child:Text(g.lastMoveEvents.map((event)=>x12oText(context,event)).join('  +  '),style:TextStyle(color:Palette.lime,fontSize:8,fontWeight:FontWeight.w900)))),
    Expanded(child:Center(child:AspectRatio(aspectRatio:1,child:Container(margin:EdgeInsets.all(7),padding:EdgeInsets.all(6),decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF20364C),Palette.ink]),borderRadius:BorderRadius.circular(20),border:Border.all(color:Palette.cyan.withValues(alpha:.3),width:1.2),boxShadow:[BoxShadow(color:Palette.cyan.withValues(alpha:.10),blurRadius:28,spreadRadius:1),BoxShadow(color:Palette.coral.withValues(alpha:.05),blurRadius:32,offset:Offset(0,12))]),
     child:GridView.builder(physics:NeverScrollableScrollPhysics(),itemCount:144,gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:12,crossAxisSpacing:3,mainAxisSpacing:3),
      itemBuilder:(_,i){final m=g.board[i],blocked=state.blockedCells.contains(i),scan=state.scannerHints.contains(i),shield=state.protectedCells.contains(i);final zr=(g.hotZoneIndex~/4)*3,zc=(g.hotZoneIndex%4)*3,row=i~/12,col=i%12,hot=row>=zr&&row<zr+3&&col>=zc&&col<zc+3;final target=targeting&&!blocked&&!shield&&(selected==ArenaAbility.block?m==null:selected==ArenaAbility.shield?m==g.turn:m==g.turn.other);final impact=_impactCell==i;final impactColor=_lastAbility==null?Palette.gold:abilityTint(_lastAbility!);return GestureDetector(onTap:()=>cell(i),child:AnimatedContainer(duration:Duration(milliseconds:220),decoration:BoxDecoration(color:blocked?Palette.coral.withValues(alpha:.2):scan?Palette.gold.withValues(alpha:.18):shield?Palette.cyan.withValues(alpha:.15):target?Palette.gold.withValues(alpha:.16):m==null?(hot?Palette.gold.withValues(alpha:.14):Palette.panel2):tint(m).withValues(alpha:.14),borderRadius:BorderRadius.circular(4),border:Border.all(color:impact?impactColor:target?Palette.gold:scan?Palette.gold:shield?Palette.cyan:g.lastMove==i&&m!=null?tint(m):hot?Palette.gold.withValues(alpha:.35):Palette.line,width:impact||target||scan||shield||g.lastMove==i?1.3:hot ? .9 : .5),boxShadow:impact||target||scan?[BoxShadow(color:(impact?impactColor:Palette.gold).withValues(alpha:.42),blurRadius:impact?12:7,spreadRadius:impact?1:0)]:null),child:Center(child:Text(blocked?'×':m?.symbol??(scan?'!':shield?'◆':target?'·':''),style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:blocked?Palette.coral:impact?impactColor:scan||target?Palette.gold:shield?Palette.cyan:m==null?Palette.muted:tint(m))))));}))))),
    Padding(padding:EdgeInsets.fromLTRB(10,5,10,12),child:Column(children:[
     Row(children:[Expanded(child:Text(x12oText(context, 'TACTICAL ABILITIES'),style:TextStyle(fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1))),Text(state.energyFor(p).toString()+'/6 '+x12oText(context,'ENERGY'),style:TextStyle(color:c,fontWeight:FontWeight.w900,fontSize:10))]),
     SizedBox(height:7),Wrap(spacing:6,runSpacing:6,children:ArenaAbility.values.map((a)=>SizedBox(width:(MediaQuery.sizeOf(context).width-34)/3,child:Material(color:Palette.panel,borderRadius:BorderRadius.circular(9),child:InkWell(onTap:g.finished||_aiThinking||(widget.vsAi&&p==Mark.o)?null:()=>ability(a),borderRadius:BorderRadius.circular(9),child:Container(padding:EdgeInsets.symmetric(vertical:9,horizontal:5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(9),border:Border.all(color:selected==a?abilityTint(a):abilityTint(a).withValues(alpha:.32),width:selected==a?1.4:1)),child:Column(children:[Icon(abilityIcon(a),color:abilityTint(a),size:17),SizedBox(height:4),Text(x12oText(context,a.title.toUpperCase()),style:TextStyle(fontSize:8,fontWeight:FontWeight.w900)),Text(a.cost.toString()+' '+x12oText(context,'ENERGY'),style:TextStyle(color:abilityTint(a),fontSize:8,fontWeight:FontWeight.w800))])))))).toList()),
     if(targeting)TextButton(onPressed:()=>setState((){selected=null;targeting=false;}),child:Text(x12oText(context, 'CANCEL TARGET'))),
     if(g.finished) ...[SizedBox(height:8),Text(winner==null?x12oText(context,'A PERFECT DRAW'):x12oText(context,'PLAYER {mark} WINS').replaceAll('{mark}',winner.symbol),style:TextStyle(color:Palette.gold,fontSize:12,fontWeight:FontWeight.w900,letterSpacing:.7)),SizedBox(height:8),FilledButton(onPressed:_resetMatch,child:Text(x12oText(context, 'PLAY AGAIN')))],
    ]))
   ])));
 }
 Color abilityTint(ArenaAbility a)=>switch(a){ArenaAbility.erase=>Palette.coral,ArenaAbility.shield=>Palette.cyan,ArenaAbility.block=>Palette.violet,ArenaAbility.swap=>Palette.gold,ArenaAbility.doubleMove=>Palette.lime,ArenaAbility.scanner=>Palette.violet};
 IconData abilityIcon(ArenaAbility a)=>switch(a){ArenaAbility.erase=>Icons.bolt_rounded,ArenaAbility.shield=>Icons.shield_rounded,ArenaAbility.block=>Icons.grid_3x3_rounded,ArenaAbility.swap=>Icons.swap_horiz_rounded,ArenaAbility.doubleMove=>Icons.double_arrow_rounded,ArenaAbility.scanner=>Icons.radar_rounded};
 Widget player(Mark m){
  final active=state.game.turn==m&&!state.game.finished,accent=tint(m),energy=state.energyFor(m);
  final name=m==Mark.x?_playerName:widget.vsAi?'X12O AI':x12oText(context,'PLAYER TWO');
  final score=m==Mark.x?state.game.xScore:state.game.oScore;
  return Expanded(child:AnimatedContainer(duration:Duration(milliseconds:260),padding:EdgeInsets.all(10),decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:active?[accent.withValues(alpha:.19),Palette.panel]:[Palette.panel2,Palette.panel]),borderRadius:BorderRadius.circular(15),border:Border.all(color:active?accent.withValues(alpha:.75):Palette.line,width:active?1.4:1),boxShadow:active?[BoxShadow(color:accent.withValues(alpha:.13),blurRadius:18)]:null),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Row(children:[Container(width:31,height:31,decoration:BoxDecoration(color:accent.withValues(alpha:.14),borderRadius:BorderRadius.circular(9),border:Border.all(color:accent.withValues(alpha:.4))),child:Center(child:Text(m.symbol,style:TextStyle(color:accent,fontSize:21,fontWeight:FontWeight.w900)))),SizedBox(width:8),Expanded(child:Text(name,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:10,fontWeight:FontWeight.w900))),Text(score.toString(),style:TextStyle(fontSize:24,height:1,color:accent,fontWeight:FontWeight.w900))]),
   SizedBox(height:9),Row(children:[Icon(Icons.bolt_rounded,color:accent,size:12),SizedBox(width:4),Text(x12oText(context,'ENERGY'),style:TextStyle(color:Palette.muted,fontSize:8,fontWeight:FontWeight.w800,letterSpacing:.8)),Spacer(),Text('$energy / 6',style:TextStyle(color:accent,fontSize:9,fontWeight:FontWeight.w900))]),
   SizedBox(height:5),Row(children:List.generate(6,(i)=>Expanded(child:AnimatedContainer(duration:Duration(milliseconds:220),height:4,margin:EdgeInsets.only(right:i==5?0:3),decoration:BoxDecoration(color:i<energy?accent:Palette.line,borderRadius:BorderRadius.circular(4),boxShadow:i<energy?[BoxShadow(color:accent.withValues(alpha:.28),blurRadius:5)]:null)))))
  ])));
 }
}
